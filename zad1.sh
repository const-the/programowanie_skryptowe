#!/bin/bash
rm -fr Zad1

mkdir Zad1

touch ./Zad1/plik1 ./Zad1/etc.txt ./Zad1/abc.txt

echo "Adam Mickiewicz wielkim poetą był" > ./Zad1/abc.txt

chmod 640 ./Zad1/plik1

ls -A /etc > ./Zad1/etc.txt

cp ./Zad1/abc.txt ~/zad1.txt

rm ./Zad1/plik1