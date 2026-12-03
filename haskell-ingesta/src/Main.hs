module Main where

import Data.Char (toLower)
import Data.List (sortOn)
import Text.Read (readMaybe)
import Parsers
import Tipos

toPrologAtom :: String -> String
toPrologAtom = map (\c -> if c == '-' then '_' else toLower c)

escapeProlog :: String -> String
escapeProlog = concatMap (\c -> if c == '\'' then "''" else [c])

eventoAHechoProlog :: EventoUnificado -> String
eventoAHechoProlog e =
  let ts   = "'" ++ escapeProlog (timestampUTC e) ++ "'"
      fte  = toPrologAtom (takeWhile (/= '.') (fuente e))
      cat  = toPrologAtom (categoria e)
      act  = maybe "ninguno" (toPrologAtom . show) (actor e)
      modu = maybe "ninguno" (toPrologAtom . show) (modulo e)
      pta  = maybe "ninguna" (toPrologAtom . show) (puerta e)
      val  = "'" ++ escapeProlog (valor e) ++ "'"
  in "evidencia(" ++ ts ++ ", " ++ fte ++ ", " ++ cat ++ ", " ++ act ++ ", " ++ modu ++ ", " ++ pta ++ ", " ++ val ++ ")."

anomaliaAHechoProlog :: RegistroAnomalia -> String
anomaliaAHechoProlog a =
  "anomalia_ingesta('" ++ escapeProlog (fuenteOrigen a) ++ "', " ++ toPrologAtom (show (tipoAnomalia a)) ++ ", '" ++ escapeProlog (explicacion a) ++ "')."

-- Generacion de SQL compatible con database/schema_evidencia1.sql
eventoASql :: EventoUnificado -> String
eventoASql e =
  let fte  = "'" ++ escapeProlog (fuente e) ++ "'"
      ts   = "'" ++ escapeProlog (timestampUTC e) ++ "'"
      act  = maybe "NULL" (\a -> "'" ++ show a ++ "'") (actor e)
      ubi  = maybe "NULL" (\m -> "'" ++ show m ++ "'") (modulo e)
      tipo = "'" ++ escapeProlog (categoria e) ++ "'"
      vNum = case (readMaybe (valor e) :: Maybe Double) of
               Just n  -> show n
               Nothing -> "NULL"
      pay  = "'" ++ escapeProlog (valor e) ++ "'"
  in "INSERT INTO evidencia_eventos (fuente, timestamp_evento, actor_id, ubicacion, tipo_evento, valor_numerico, payload_crudo, estado_integridad) VALUES ("
     ++ fte ++ ", " ++ ts ++ ", " ++ act ++ ", " ++ ubi ++ ", " ++ tipo ++ ", " ++ vNum ++ ", " ++ pay ++ ", 'VALIDO');"

anomaliaASql :: RegistroAnomalia -> String
anomaliaASql a =
  let fte  = "'" ++ escapeProlog (fuenteOrigen a) ++ "'"
      tipo = "'ANOMALIA_" ++ map (\c -> if c == ' ' then '_' else c) (show (tipoAnomalia a)) ++ "'"
      pay  = "'" ++ escapeProlog (explicacion a ++ " | Linea: " ++ lineaCruda a) ++ "'"
      est  = if tipoAnomalia a == Corrupto then "'CORRUPTO'" else "'AMBIGUO'"
  in "INSERT INTO evidencia_eventos (fuente, timestamp_evento, actor_id, ubicacion, tipo_evento, valor_numerico, payload_crudo, estado_integridad) VALUES ("
     ++ fte ++ ", NULL, NULL, NULL, " ++ tipo ++ ", NULL, " ++ pay ++ ", " ++ est ++ ");"

main :: IO ()
main = do
  rawTarjetas    <- readFile "../../data/raw/tarjetas.csv"
  rawPresencia   <- readFile "../../data/raw/presencia.csv"
  rawTemperatura <- readFile "../../data/raw/temperatura.csv"
  rawRadio       <- readFile "../../data/raw/radio.txt"
  rawEnergia     <- readFile "../../data/raw/energia.json"
  rawBitacora    <- readFile "../../data/raw/bitacora.txt"

  let combinado = procesarTarjetas rawTarjetas
               <> procesarPresencia rawPresencia
               <> procesarTemperatura rawTemperatura
               <> procesarRadio rawRadio
               <> procesarEnergia rawEnergia
               <> procesarBitacora rawBitacora

      ordenados = sortOn timestampUTC (eventosValidos combinado)
      contradicciones = detectarContradicciones ordenados
      todasAnomalias = anomalias combinado ++ contradicciones

      salidaProlog = unlines $
        [ "% ARCHIVO GENERADO AUTOMATICAMENTE POR HASKELL (C1)"
        , ":- discontiguous evidencia/7."
        , ""
        ] ++ map eventoAHechoProlog ordenados
          ++ ["", "% RASTRO DE ANOMALIAS Y CONTRADICCIONES"]
          ++ map anomaliaAHechoProlog todasAnomalias

      salidaSql = unlines $
        [ "-- CARGA INICIAL GENERADA AUTOMATICAMENTE POR HASKELL (C1)"
        , "INSERT INTO personal_estacion (actor_id, nombre_real, rol, nivel_acceso) VALUES"
        , "('JS01', 'Tomas Okafor', 'Jefe de estacion', 5),"
        , "('DV02', 'Daniel Vidal', 'Medico', 2),"
        , "('MR03', 'Marta Ruiz', 'Ingeniera electrica', 4),"
        , "('LP04', 'Lucas Petrov', 'Radiooperador', 3),"
        , "('AK05', 'Aiko Kimura', 'Biologa', 2),"
        , "('IV07', 'Irene Valcarcel', 'Glaciologa', 3)"
        , "ON CONFLICT (actor_id) DO NOTHING;"
        , ""
        ] ++ map eventoASql ordenados
          ++ ["", "-- REGISTRO DE ANOMALIAS DETECTADAS (C1)"]
          ++ map anomaliaASql todasAnomalias

  writeFile "../../prolog-motor/hechos_ingesta.pl" salidaProlog
  writeFile "../../database/03_carga_ingesta.sql" salidaSql
  putStrLn $ "[HASKELL-C1] Ingesta completada: " ++ show (length ordenados) ++ " eventos y " ++ show (length todasAnomalias) ++ " anomalias exportadas a Prolog y SQL."
