
create table TERMINALES
(
    ID          NUMBER generated as identity
        constraint TERMINALES_PK
            primary key,
    DESCRIPCION VARCHAR2(50) not null
)
/

comment on table TERMINALES is 'terminales de transporte de medellin'
/

comment on column TERMINALES.ID is 'identificador de la terminal'
/

comment on column TERMINALES.DESCRIPCION is 'nombre de la terminales'
/

create table VEHICULOS
(
    ID          NUMBER generated as identity
        constraint VEHICULOS_PK
            primary key,
    DESCRIPCION VARCHAR2(50) not null
)
/

comment on table VEHICULOS is 'tipos de vehiculos usados por las empresas de transporte'
/

comment on column VEHICULOS.ID is 'identificador del vehiculo'
/

comment on column VEHICULOS.DESCRIPCION is 'nombre del tipo de vehiculo'
/

create table EMPRESAS
(
    ID          NUMBER generated as identity
        constraint EMPRESAS_PK
            primary key,
    DESCRIPCION VARCHAR2(50) not null
)
/

comment on table EMPRESAS is 'empresas de prestacion de servicio de transporte'
/

comment on column EMPRESAS.ID is 'identificador de la empresa'
/

comment on column EMPRESAS.DESCRIPCION is 'nombre de la empresa'
/

create table SUBREGIONES
(
    ID          NUMBER generated as identity
        constraint SUBREGIONES_PK
            primary key,
    DESCRIPCION VARCHAR2(50) not null
)
/

comment on table SUBREGIONES is 'subregiones del valle de aburra'
/

comment on column SUBREGIONES.ID is 'identificador de la subregion'
/

comment on column SUBREGIONES.DESCRIPCION is 'nombre de la subregion'
/

create table CIUDADES
(
    ID           NUMBER generated as identity
        constraint CIUDADES_PK
            primary key,
    SUBREGION_ID NUMBER       not null
        constraint CIUDAD_SUBREGION___FK
            references SUBREGIONES,
    DESCRIPCION  VARCHAR2(50) not null
)
/

comment on table CIUDADES is 'ciudades del valle de aburra'
/

comment on column CIUDADES.ID is 'indentificador de la ciudad'
/

comment on column CIUDADES.SUBREGION_ID is 'subregion a la que pertenece la ciudad'
/

comment on column CIUDADES.DESCRIPCION is 'nmbre de la ciudad'
/

create table VIAJES
(
    ID                 NUMBER generated as identity
        constraint VIAJES_PK
            primary key,
    TERMINAL_ID        NUMBER not null
        constraint TERMINAL___FK
            references TERMINALES,
    EMPRESA_ID         NUMBER not null
        constraint EMPRESA___FK
            references EMPRESAS,
    CIUDAD_ID          NUMBER not null
        constraint CIUDAD___FK
            references CIUDADES,
    VEHICULO_ID        NUMBER not null
        constraint VEHICULO___FK
            references VEHICULOS,
    FECHA_SALIDA       DATE   not null,
    FECHA_LLEGADA      DATE   not null,
    CANTIDAD_PASAJEROS NUMBER not null
)
/

comment on table VIAJES is 'lista de viajes realizados a las terminales de transporte de medellin'
/

comment on column VIAJES.ID is 'identificador del viaje'
/

comment on column VIAJES.TERMINAL_ID is 'identificador de la teminal del viaje'
/

comment on column VIAJES.EMPRESA_ID is 'identificador de la empresa prestadora del viaje'
/

comment on column VIAJES.CIUDAD_ID is 'ciudad origen del viaje'
/

comment on column VIAJES.VEHICULO_ID is 'identificador del vehiculo usado en el viaje'
/

comment on column VIAJES.FECHA_SALIDA is 'fecha de salida dela ciudad origen'
/

comment on column VIAJES.FECHA_LLEGADA is 'fecha de llegada a la terminal asociada'
/

comment on column VIAJES.CANTIDAD_PASAJEROS is 'cantidad de pasajeros en el viaje'
/

