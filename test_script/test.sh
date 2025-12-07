#!/bin/bash

BIN="../bin/vcf2alnfasta"
DATA="../test_data"

run_test () {
    name=$1
    cmd=$2
    expected=$3
    output=$(mktemp)

    eval "$cmd" > "$output"

    if diff -q "$output" "$expected" > /dev/null; then
        echo "[OK] $name"
    else
        echo "[NG] $name"
        echo "---- diff ----"
        diff "$output" "$expected"
        echo "--------------"
    fi

    rm "$output"
}

# ===== Test Case 1 =====
run_test "test1 vcf" \
    "$BIN --vcf $DATA/test1.vcf" \
    "$DATA/test1_out.fasta"

gzip -k $DATA/test1.vcf
run_test "test1 gzip" \
    "$BIN --gzvcf $DATA/test1.vcf.gz" \
    "$DATA/test1_out.fasta"
rm $DATA/test1.vcf.gz

run_test "test1 stdin" \
    "cat $DATA/test1.vcf | $BIN --vcf -" \
    "$DATA/test1_out.fasta"

# ===== Test Case 2 =====
run_test "test2 vcf" \
    "$BIN --vcf $DATA/test2.vcf" \
    "$DATA/test2_out.fasta"

gzip -k $DATA/test2.vcf
run_test "test2 gzip" \
    "$BIN --gzvcf $DATA/test2.vcf.gz" \
    "$DATA/test2_out.fasta"
rm $DATA/test2.vcf.gz

run_test "test2 stdin" \
    "cat $DATA/test2.vcf | $BIN --vcf -" \
    "$DATA/test2_out.fasta"
