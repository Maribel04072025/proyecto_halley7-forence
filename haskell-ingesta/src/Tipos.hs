module Tipos where

data Modulo = COM | DOR | LAB_A | LAB_B | GEN | RAD | ALM | EXT
  deriving (Show, Eq, Ord)

data Puerta = P1 | P2 | P3 | P4 | P5 | P6 | P7 | P8
  deriving (Show, Eq, Ord)

data PersonaId = JS01 | DV02 | MR03 | LP04 | AK05 | IV07
  deriving (Show, Eq, Ord)

data SeveridadAnomalia
  = Corrupto
  | Duplicado
  | AliasNormalizado
  | FormatoReparado
  | Contradiccion
  deriving (Show, Eq)

data EventoUnificado = EventoUnificado
  { timestampUTC :: String
  , fuente       :: String
  , categoria    :: String
  , actor        :: Maybe PersonaId
  , modulo       :: Maybe Modulo
  , puerta       :: Maybe Puerta
  , valor        :: String
  } deriving (Show, Eq)

data RegistroAnomalia = RegistroAnomalia
  { fuenteOrigen :: String
  , lineaCruda   :: String
  , tipoAnomalia :: SeveridadAnomalia
  , explicacion  :: String
  } deriving (Show, Eq)

data ResultadoIngesta = ResultadoIngesta
  { eventosValidos :: [EventoUnificado]
  , anomalias      :: [RegistroAnomalia]
  } deriving (Show, Eq)

instance Semigroup ResultadoIngesta where
  (ResultadoIngesta e1 a1) <> (ResultadoIngesta e2 a2) =
    ResultadoIngesta (e1 ++ e2) (a1 ++ a2)

instance Monoid ResultadoIngesta where
  mempty = ResultadoIngesta [] []
