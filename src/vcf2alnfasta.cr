# require
require "compress/gzip"
require "option_parser"

VERSION="0.1.0"

module Vcf2alnfasta
  extend self
  
  # unite nucleotide code. For 1 site of 1 sample. 
  # ex) nuc_unite(Set{'A','T'})  # => 'W'
  def nuc_unite(nuc : Set(Char))
    case nuc
    when Set{'A'}
      return 'A'
    when Set{'C'}
      return 'C'
    when Set{'G'}
      return 'G'
    when Set{'T'}
      return 'T'
    when Set{'A', 'G'}
      return 'R'
    when Set{'C', 'T'}
      return 'Y'
    when Set{'G', 'C'}
      return 'S'
    when Set{'A', 'T'}
      return 'W'
    when Set{'G', 'T'}
      return 'K'
    when Set{'A', 'C'}
      return 'M'
    when Set{'C', 'G', 'T'}
      return 'B'
    when Set{'A', 'G', 'T'}
      return 'D'
    when Set{'A', 'C', 'T'}
      return 'H'
    when Set{'A', 'C', 'G'}
      return 'V'
    else
      return 'N'
    end
  end


  # generate new allele (IUPAC ambiguity) from allele sets. For 1 sample. INPUT: "ref allele" and "array of alleles".
  # ex) gen_new_allele("ATG",["ATA","ATG"]) # => "ATR"
  # alleles and ref-allele shoud be of the same length.
  def gen_new_allele(ref : String, alleles : Array(String))
    new_nucs = [] of Char
    i=0
    ref.chars.each do
      obs_nuc = Set(Char).new
      alleles.each do |allele|
        obs_nuc << allele[i]
      end
      new_nucs << nuc_unite(obs_nuc)
      i = i + 1
    end
    return new_nucs.join
  end

  # is indel in an individual?
  def is_indel_indiv(ref : String, alleles : Array(String))
    if alleles.includes?("*") # long spanning deletion should be treated as indel, and the column should be discarded.
      return true
    else
      allele_length = [] of Int32
      alleles.each do |allele|
        allele_length << allele.size
      end
      
      if allele_length.uniq.size == 1 && allele_length.uniq[0] == ref.size
        return false
      else
        return true
      end
    end
  end
  
  # generate new column. For multiple sample sets. INPUT: "Strings of vcf line"
  def gen_new_column(line : String)
    rec = line.split
    ref = rec[3]
    alt = rec[4].split(sep=",")
    format = rec[9..-1]

    new_column = [] of String

    # process each sample
    format.each do |sample|
      gt=sample.split(sep=":")[0].split(/\/|\|/).uniq  # unique allele-indices of sample

      if gt == ["."] # missing should be "N+"
        new_allele = "N"*ref.size
      else
        alleles = [] of String # Array of alleles (in nucleotide)
        gt.each do |allele|
          if allele.to_i32 == 0
            alleles << ref
          else
            alleles << alt[allele.to_i32 - 1]
          end
        end

        # If the alleles of the sample are indel compared with ref, the column should be discarded.
        if is_indel_indiv(ref, alleles) == true 
          return Array.new(format.size, "")
        # else, the alleles are in the same length, generate new allele(in iupac)
        else
          new_allele = gen_new_allele(ref, alleles) 
        end
      end
      
      new_column << new_allele
    end
    return new_column
  end
  

  # process vcf file
  def process_vcf(file, tmp)
    samples = [] of String
    
    File.each_line(file) do |line|
      if line.starts_with?("#CHROM")
        samples = line.split[9..-1]
      elsif !line.starts_with?("##")
        new_column = gen_new_column(line)
        tmp.puts(new_column.join(','))
      end
    end
    return samples
  end

  # process gzvcf vile
  def process_gzvcf(file, tmp)
    samples = [] of String
    
    gz = Compress::Gzip::Reader.new(file)
    gz.each_line do |line|
      if line.starts_with?("#CHROM")
        samples = line.split[9..-1]
      elsif !line.starts_with?("##")
        new_column = gen_new_column(line)
        tmp.puts(new_column.join(','))
      end
    end
    return samples
  end

  # process stdin vcf
  def process_stdin(tmp)
    samples = [] of String
    
    STDIN.each_line do |line|
      if line.starts_with?("#CHROM")
        samples = line.split[9..-1]
      elsif !line.starts_with?("##")
        new_column = gen_new_column(line)
        tmp.puts(new_column.join(','))
      end
    end
    return samples
  end

    # output
  def output(samples : Array(String), tempfile)
    i = 0
    samples.each do |sample|
      print(">", sample, "\n")
      seq = File.each_line(tempfile.path) do |line|
        print line.split(sep=",")[i]
      end
      puts seq
      i = i + 1
    end

  end
end


# ARG
vcf_filepath = ""
vcf = false
gzvcf_filepath = ""
gzvcf = false

option_parser = OptionParser.parse do |parser|
  parser.banner = "Usage: vcf2alnfasta --vcf INPUT.vcf > OUTPUT.fa\n        or\n       vcf2alnfasta --gzvcf INPUT.vcf.gz > OUTPUT.fa\n        or\n       cat INPUT.vcf | vcf2alnfasta --vcf - > OUTPUT.fa\n\nConvert vcf to aligned fasta."

  parser.on "-v", "--version", "Show version." do
    puts VERSION
    exit
  end
  parser.on "-h", "--help", "Show this help message." do
    puts parser
    exit
  end
  parser.on "--vcf vcf", "Path to input vcf. \'-\' for STDIN." do |input|
    vcf_filepath = input
    vcf = true
  end
  parser.on "--gzvcf gzvcf", "Path to input gzvcf." do |input|
    gzvcf_filepath = input
    gzvcf = true
  end
  parser.missing_option do |option_flag|
    STDERR.puts "ERROR: #{option_flag} is missing something."
    STDERR.puts ""
    STDERR.puts parser
    exit(1)
  end
  if ARGV.size == 0
    STDERR.puts parser
    exit(1)
  end
end


# run
tempfile = File.tempfile("temp")
begin
  if vcf == true && gzvcf == false
    if vcf_filepath == "-"
        samples = Vcf2alnfasta.process_stdin(tempfile)
    else
        samples = Vcf2alnfasta.process_vcf(vcf_filepath, tempfile)
    end
  elsif vcf == false && gzvcf == true
    samples = Vcf2alnfasta.process_gzvcf(gzvcf_filepath, tempfile)
  else
    puts "wrong arguments?"
    exit
  end
  tempfile.close

  Vcf2alnfasta.output(samples, tempfile)
ensure
  tempfile.delete
end
