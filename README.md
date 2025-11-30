# vcf2alnfasta
Convert vcf to (aligned-)FASTA  
[![DOI](https://zenodo.org/badge/1106889187.svg)](https://doi.org/10.5281/zenodo.17768268)  

## Brief description
This is a simple Crystal-program and written under Crystal 1.17.1.  
It takes vcf as input and outputs (aligned-)FASTA file.  

## Features
SNP, MNP, and haplotype without indel are converted to nucleotide sequences.  

If one or more samples have following alleles, the site is regarded to be indel-containing and discarded.  
(So, whether indel or not is decided based on `INFO/GT` field, not only `ALT` and `REF` field)  
* allele with different length from ref-allele  
* spanning or overlapping deletion ( `*` allele)  

Any ploidy is acceptable, and heterozygous sites are written in IUPAC ambiguity codes.  
Missing allele is written as `N`* (same length as ref-allele).  
If the input is all-site vcf, coded invariant sites are also written in the output.  

## Installation
Go to `vcf2alnfast` directory and type:

```
mkdir ./bin && crystal build --release -o ./bin/ ./src/vcf2alnfasta.cr
```
This will compile the source code to the executable binary file (`./bin/vcf2alnfasta`).  
Crystal language can be easily installed by following [Crystal Docs](https://crystal-lang.org/install/).

## Usage
```
Usage: vcf2alnfasta --vcf INPUT.vcf > OUTPUT.fa
        or
       vcf2alnfasta --gzvcf INPUT.vcf.gz > OUTPUT.fa
        or
       cat INPUT.vcf | vcf2alnfasta --vcf - > OUTPUT.fa

    -v, --version                    Show version.
    -h, --help                       Show this help message.
    --vcf vcf                        Path to input vcf. '-' for STDIN.
    --gzvcf gzvcf                    Path to input gzvcf.
```
The input vcf can be gzipped or STDIN.  

## Example
`vcf2alnfasta` can take STDIN as input.  
So, using pipe and other sophisticated vcf handling tools (for example, `bcftools`, `vcftools`, `vcflib`, and so on), detailed filtering and fasta-converting can be done in one line.  

If we want sites with "Minimum of samples >= 4", type
```
bcftools view -i 'N_SAMPLES-N_MISSING >= 4' INPUT.vcf.gz | vcf2alnfasta --vcf - > OUTPUT.fasta
```
