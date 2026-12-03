Write-Host "==========================================================" -ForegroundColor Yellow
Write-Host "   SISTEMA FORENSE HALLEY-7 - ARRANQUE INTEGRADO (C1-C6)  " -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Yellow

Write-Host "`n[1/5] Ejecutando ingesta pura en Haskell (C1)..." -ForegroundColor Cyan
Push-Location haskell-ingesta\src
ghc Main.hs -o ingesta.exe
.\ingesta.exe
Pop-Location

Write-Host "`n[2/5] Levantando PostgreSQL en Docker e inicializando esquema + ingesta (C5)..." -ForegroundColor Cyan
docker compose down -v
docker compose up -d
Write-Host "Esperando 6 segundos a que PostgreSQL cargue las tablas y los 56 eventos..." -ForegroundColor DarkGray
Start-Sleep -Seconds 6

Write-Host "`n[3/5] Verificando motor logico SWI-Prolog (C2)..." -ForegroundColor Cyan
swipl -q -s prolog-motor\forense.pl -g "anomalia_termica_almacen(TS, Temp, _), format('[PROLOG-OK] Anomalia termica verificada a las ~w (~w C)~n', [TS, Temp])" -t halt

Write-Host "`n[4/5] Compilando nucleo concurrente Java (C3/C4) y orquestador OCaml (C6)..." -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path java-core\bin | Out-Null
javac -cp "java-core\lib\postgresql.jar" -d java-core\bin java-core\src\*.java
docker run --rm -v "${PWD}:/app" -w /app ocaml/opam:alpine ocamlc -I +unix unix.cma servicio-orquestador/orquestador.ml -o servicio-orquestador/orquestador_linux

Write-Host "`n[5/5] Iniciando Servidor Central Halley-7 (Puertos 9001 Telemetria / 9002 Investigadores)..." -ForegroundColor Green
java -cp "java-core\bin;java-core\lib\postgresql.jar" HalleyCoreServer