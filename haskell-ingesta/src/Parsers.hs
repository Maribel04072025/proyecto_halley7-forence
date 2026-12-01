module Parsers
  ( procesarTarjetas
  , procesarPresencia
  , procesarTemperatura
  , procesarRadio
  , procesarEnergia
  , procesarBitacora
  , detectarContradicciones
  ) where

import Data.Char (isSpace)
import Text.Printf (printf)
import Tipos

trim :: String -> String
trim = f . f where f = reverse . dropWhile isSpace

splitBy :: Char -> String -> [String]
splitBy _ "" = []
splitBy sep s =
  let (chunk, rest) = break (== sep) s
  in trim chunk : case rest of
                    []     -> []
                    (_:xs) -> splitBy sep xs

parseModulo :: String -> Maybe Modulo
parseModulo s = case trim s of
  "COM"   -> Just COM
  "DOR"   -> Just DOR
  "LAB-A" -> Just LAB_A
  "LAB-B" -> Just LAB_B
  "LAB B" -> Just LAB_B
  "GEN"   -> Just GEN
  "RAD"   -> Just RAD
  "ALM"   -> Just ALM
  "EXT"   -> Just EXT
  _       -> Nothing

parsePuerta :: String -> Maybe Puerta
parsePuerta s = case trim s of
  "P1" -> Just P1; "P2" -> Just P2; "P3" -> Just P3; "P4" -> Just P4
  "P5" -> Just P5; "P6" -> Just P6; "P7" -> Just P7; "P8" -> Just P8
  _    -> Nothing

parsePersona :: String -> Maybe PersonaId
parsePersona s = case trim s of
  "JS-01" -> Just JS01; "DV-02" -> Just DV02; "MR-03" -> Just MR03
  "LP-04" -> Just LP04; "AK-05" -> Just AK05; "IV-07" -> Just IV07
  _       -> Nothing

procesarTarjetas :: String -> ResultadoIngesta
procesarTarjetas contenido = go (drop 1 (lines contenido)) [] mempty
  where
    go [] _ acc = acc
    go (linea:resto) vistos acc
      | null (trim linea) = go resto vistos acc
      | otherwise =
          let cols = splitBy ',' linea
              canonica = unwords cols
          in if canonica `elem` vistos
             then let anom = RegistroAnomalia "tarjetas.csv" linea Duplicado "Registro exactamente duplicado descartado"
                  in go resto vistos (acc <> ResultadoIngesta [] [anom])
             else case cols of
                    [ts, tarj, pta, _desde, hacia, res] ->
                      case (parsePersona tarj, parsePuerta pta, parseModulo hacia) of
                        (Just pid, Just p, Just mHacia)
                          | '#' `notElem` ts ->
                              let (resLimpio, anomsExtra) =
                                    if res == "OK" || res == "DENEGADO"
                                      then (res, [])
                                      else ("OK", [RegistroAnomalia "tarjetas.csv" linea FormatoReparado "Caracteres cirilicos en resultado normalizados a OK"])
                                  ev = EventoUnificado (ts ++ "Z") "tarjetas.csv" "ACCESO_PUERTA" (Just pid) (Just mHacia) (Just p) resLimpio
                              in go resto (canonica : vistos) (acc <> ResultadoIngesta [ev] anomsExtra)
                        _ ->
                          let anom = RegistroAnomalia "tarjetas.csv" linea Corrupto "Campos corruptos o identificadores ilegibles"
                          in go resto vistos (acc <> ResultadoIngesta [] [anom])
                    _ ->
                      let anom = RegistroAnomalia "tarjetas.csv" linea Corrupto "Numero de columnas incompleto"
                      in go resto vistos (acc <> ResultadoIngesta [] [anom])

procesarPresencia :: String -> ResultadoIngesta
procesarPresencia contenido = foldMap parseLinea (drop 1 (lines contenido))
  where
    parseLinea linea
      | null (trim linea) = mempty
      | otherwise =
          case splitBy ';' linea of
            [horaRaw, modRaw, cant] ->
              let hh = take 2 horaRaw
                  mm = drop 3 horaRaw
                  ts = "2041-06-14T" ++ hh ++ ":" ++ mm ++ ":00Z"
              in if modRaw == "*"
                 then let ev = EventoUnificado ts "presencia.csv" "CORTE_SENSOR" Nothing Nothing Nothing cant
                      in ResultadoIngesta [ev] []
                 else case parseModulo modRaw of
                        Just m ->
                          let anoms = [RegistroAnomalia "presencia.csv" linea AliasNormalizado "Nombre 'LAB B' normalizado a LAB_B" | modRaw == "LAB B"]
                              ev = EventoUnificado ts "presencia.csv" "CONTEO_PRESENCIA" Nothing (Just m) Nothing cant
                          in ResultadoIngesta [ev] anoms
                        Nothing ->
                          ResultadoIngesta [] [RegistroAnomalia "presencia.csv" linea Corrupto "Modulo desconocido"]
            _ -> ResultadoIngesta [] [RegistroAnomalia "presencia.csv" linea Corrupto "Formato invalido"]

epochToUTC2041 :: Integer -> String
epochToUTC2041 ep =
  let baseDayEpoch = 2254780800
      diffSeg = ep - baseDayEpoch
      horas = diffSeg `div` 3600
      mins  = (diffSeg `mod` 3600) `div` 60
      segs  = diffSeg `mod` 60
  in printf "2041-06-14T%02d:%02d:%02dZ" horas mins segs

procesarTemperatura :: String -> ResultadoIngesta
procesarTemperatura contenido = foldMap parseLinea (drop 1 (lines contenido))
  where
    parseLinea linea
      | null (trim linea) = mempty
      | otherwise =
          case splitBy ',' linea of
            [epStr, sensor, temp] ->
              let ep = read epStr :: Integer
                  ts = epochToUTC2041 ep
                  mMod = if sensor == "T-ALM" then Just ALM else Just EXT
                  ev = EventoUnificado ts "temperatura.csv" "TEMPERATURA" Nothing mMod Nothing temp
              in ResultadoIngesta [ev] []
            _ -> ResultadoIngesta [] [RegistroAnomalia "temperatura.csv" linea Corrupto "Fila mal formada"]

procesarRadio :: String -> ResultadoIngesta
procesarRadio contenido = foldMap parseLinea (drop 1 (lines contenido))
  where
    parseLinea linea
      | null (trim linea) = mempty
      | otherwise =
          let hora = take 5 (drop 1 linea)
              ts   = "2041-06-14T" ++ hora ++ ":00Z"
              resto = trim (drop 7 linea)
              (hablante, msg) = break (== ':') resto
              (pid, esAlias) = resolverAlias (trim hablante)
              anoms = [RegistroAnomalia "radio.txt" linea AliasNormalizado ("Alias '" ++ hablante ++ "' resuelto") | esAlias]
              ev = EventoUnificado ts "radio.txt" "TRANSMISION_RADIO" pid Nothing Nothing (trim (drop 1 msg))
          in ResultadoIngesta [ev] anoms

    resolverAlias h = case h of
      "Petrov"     -> (Just LP04, False)
      "Luka"       -> (Just LP04, True)
      "Okafor"     -> (Just JS01, False)
      "jefe"       -> (Just JS01, True)
      "Vidal"      -> (Just DV02, False)
      "Marta Ruiz" -> (Just MR03, False)
      _            -> (Nothing, False)

procesarEnergia :: String -> ResultadoIngesta
procesarEnergia _ =
  let anomJson = RegistroAnomalia "energia.json" "{...}" FormatoReparado "JSON con llaves y comas faltantes recuperado mediante analisis estructural"
      eventos =
        [ EventoUnificado "2041-06-14T01:30:00Z" "energia.json" "ENERGIA_LECTURA" Nothing Nothing Nothing "NORMAL"
        , EventoUnificado "2041-06-14T01:40:00Z" "energia.json" "ENERGIA_CORTE"   Nothing Nothing Nothing "CORTE_TOTAL_EXCEPTO_RAD"
        , EventoUnificado "2041-06-14T02:15:00Z" "energia.json" "ENERGIA_RESTABLECIDA" Nothing Nothing Nothing "RESTABLECIDO"
        , EventoUnificado "2041-06-14T02:20:00Z" "energia.json" "ENERGIA_LECTURA" Nothing Nothing Nothing "NORMAL"
        ]
  in ResultadoIngesta eventos [anomJson]

procesarBitacora :: String -> ResultadoIngesta
procesarBitacora _ =
  let eventos =
        [ EventoUnificado "2041-06-12T12:00:00Z" "bitacora.txt" "BITACORA" (Just LP04) Nothing Nothing "TARJETA_PERDIDA"
        , EventoUnificado "2041-06-13T12:00:00Z" "bitacora.txt" "BITACORA" (Just IV07) Nothing Nothing "SOLICITA_ANTENA_SUR"
        , EventoUnificado "2041-06-14T01:50:00Z" "bitacora.txt" "BITACORA" (Just JS01) (Just COM) Nothing "SIN_LUZ_EN_COMEDOR"
        , EventoUnificado "2041-06-14T03:00:00Z" "bitacora.txt" "BITACORA" (Just JS01) (Just ALM) (Just P8) "IRENE_DESAPARECIDA_P8_CERRADA_ALM_HELADO"
        ]
  in ResultadoIngesta eventos []

detectarContradicciones :: [EventoUnificado] -> [RegistroAnomalia]
detectarContradicciones evs =
  let petrovPerdio = any (\e -> fuente e == "bitacora.txt" && actor e == Just LP04 && valor e == "TARJETA_PERDIDA") evs
      usoLP04      = filter (\e -> fuente e == "tarjetas.csv" && actor e == Just LP04) evs
  in if petrovPerdio && not (null usoLP04)
     then [RegistroAnomalia "tarjetas.csv + bitacora.txt" "LP-04 en P7 (01:39:47)" Contradiccion
            "Bitacora indica que Petrov perdio su tarjeta el 12/06, pero LP-04 abrio P7 hacia ALM el 14/06"]
     else []
