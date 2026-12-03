Write-Host "1. Levantando PostgreSQL en Docker..." -ForegroundColor Cyan
docker-compose up -d

Write-Host "2. Compilando nucleo concurrente en Java..." -ForegroundColor Cyan
javac -cp "java-core\lib\postgresql.jar" -d java-core\bin java-core\src\*.java

Write-Host "3. Compilando simulador y orquestador en OCaml..." -ForegroundColor Cyan
docker run --rm -v "${PWD}:/app" -w /app ocaml/opam:alpine ocamlc -I +unix unix.cma servicio-orquestador/orquestador.ml -o servicio-orquestador/orquestador_linux

Write-Host "Todo listo. Iniciando servidor Java en puertos 9001 y 9002..." -ForegroundColor Green
java -cp "java-core\bin;java-core\lib\postgresql.jar" HalleyCoreServer