module Main where

import Data.Char (toLower)
import Data.List (sortOn)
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

  writeFile "../../prolog-motor/hechos_ingesta.pl" salidaProlog
  putStrLn $ "Ingesta completada: " ++ show (length ordenados) ++ " eventos unificados y " ++ show (length todasAnomalias) ++ " anomalias registradas."
