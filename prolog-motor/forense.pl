% ==============================================================================
% MOTOR DE DEDUCCION FORENSE HALLEY-7 (Capacidad C2)
% ==============================================================================
:- consult('hechos_ingesta.pl').

% --- 1. DATOS DE REFERENCIA DE LA ESTACION ---
persona(js01, 'Tomas Okafor', jefe_estacion, 'JS-01').
persona(dv02, 'Daniel Vidal', medico, 'DV-02').
persona(mr03, 'Marta Ruiz', ingeniera_electrica, 'MR-03').
persona(lp04, 'Lucas Petrov', radiooperador, 'LP-04').
persona(ak05, 'Aiko Kimura', biologa, 'AK-05').
persona(iv07, 'Irene Valcarcel', glaciologa, 'IV-07').

autorizacion(js01, P) :- member(P, [p2, p3, p4, p5, p7, p8]).
autorizacion(dv02, P) :- member(P, [p2, p3]).
autorizacion(mr03, P) :- member(P, [p2, p4, p5, p7]).
autorizacion(lp04, P) :- member(P, [p2, p5, p7]).
autorizacion(ak05, P) :- member(P, [p2, p3]).
autorizacion(iv07, P) :- member(P, [p2, p3, p4]).

puerta(p1, com, dor, no).
puerta(p2, dor, lab_a, si).
puerta(p3, lab_a, lab_b, si).
puerta(p4, lab_b, gen, si).
puerta(p5, gen, rad, si).
puerta(p6, rad, com, no).
puerta(p7, gen, alm, si).
puerta(p8, alm, ext, si).

% --- 2. CONECTIVIDAD Y TIEMPOS (Sin ciclos infinitos) ---
conectado(M1, M2, Puerta) :- puerta(Puerta, M1, M2, _).
conectado(M1, M2, Puerta) :- puerta(Puerta, M2, M1, _).

ruta_posible(Origen, Destino, Ruta, TiempoMin) :-
    buscar_ruta(Origen, Destino, [Origen], RutaRev, 0, TiempoMin),
    reverse(RutaRev, Ruta).

buscar_ruta(Actual, Actual, Visitados, Visitados, Tiempo, Tiempo).
buscar_ruta(Actual, Destino, Visitados, RutaFinal, TiempoAcum, TiempoTotal) :-
    conectado(Actual, Siguiente, _),
    \+ member(Siguiente, Visitados),
    NuevoTiempo is TiempoAcum + 2,
    buscar_ruta(Siguiente, Destino, [Siguiente | Visitados], RutaFinal, NuevoTiempo, TiempoTotal).

recorrido_viable(Origen, Destino, MaxMinutos, Ruta, TiempoNecesario) :-
    ruta_posible(Origen, Destino, Ruta, TiempoNecesario),
    TiempoNecesario =< MaxMinutos.

% --- 3. ESTADO DE ENERGIA Y REGLAS DE ACCESO ---
durante_apagon(TS) :-
    TS @>= '2041-06-14T01:40:00Z',
    TS @=< '2041-06-14T02:15:00Z'.

puede_cruzar(_, Puerta, _, puerta_sin_lector, estacion_csv(Puerta, sin_lector)) :-
    puerta(Puerta, _, _, no).

puede_cruzar(_, Puerta, TS, desbloqueo_por_apagon,
    energia_json('2041-06-14T01:40:00Z', corte_desbloquea_puertas_internas)) :-
    puerta(Puerta, _, _, si),
    Puerta \= p8,
    durante_apagon(TS).

puede_cruzar(_, p8, _, palanca_emergencia,
    regla_estacion('P8 tiene palanca de emergencia que abre sin tarjeta ni registro')).

puede_cruzar(Persona, Puerta, TS, tarjeta_autorizada,
    evidencia(TS, tarjetas, acceso_puerta, Persona, _, Puerta, 'OK')) :-
    autorizacion(Persona, Puerta),
    \+ durante_apagon(TS).

% --- 4. HONESTIDAD EPISTEMICA: VERDADERO vs POSIBLE vs FALSO ---
estado_presencia(Persona, Modulo, TS, confirmado, [tarjeta_confirmada(Puerta, TS)]) :-
    evidencia(TS, tarjetas, acceso_puerta, Persona, Modulo, Puerta, 'OK').

estado_presencia(Persona, Modulo, TS, imposible_falso, [acceso_denegado(Puerta, TS)]) :-
    evidencia(TS, tarjetas, acceso_puerta, Persona, Modulo, Puerta, 'DENEGADO').

estado_presencia(Persona, Modulo, TS, no_se_puede_saber_pero_posible, Evidencias) :-
    durante_apagon(TS),
    persona(Persona, _, _, _),
    member(Modulo, [com, dor, lab_a, lab_b, gen, rad, alm, ext]),
    Evidencias = [
        sensor_apagado('presencia.csv 01:40 SIN ENERGIA'),
        puertas_internas_libres('energia.json corte 01:40-02:15')
    ].

% --- 5. DEDUCCION DEL MISTERIO DE HALLEY-7 ---
anomalia_termica_almacen(TS, TempActual, Evidencias) :-
    evidencia(TS, temperatura, temperatura, ninguno, alm, ninguna, TempStr),
    atom_number(TempStr, TempActual),
    TempActual < 0.0,
    Evidencias = [
        caida_brusca_temperatura(TS, TempActual),
        puerta_exterior_abierta_sin_registro(p8, palanca_emergencia),
        testimonio_radio('02:31 Luka escucho la puerta exterior durante el corte'),
        bitacora_jefe('03:00 P8 cerrada pero almacen helado e Irene desaparecida')
    ].
