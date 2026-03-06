import 'package:flutter/material.dart';

enum Branch {
  casaCentral('CC0001', 'CASA CENTRAL', Icons.business, Color(0xff3191E0)),
  puntoFijo('TI00001', 'Sucursal Punto Fijo', Icons.store, Color(0xffE03183)),
  valencia('TI00002', 'Agencia Valencia', Icons.store, Color(0xff8A8CE9)),
  acariguaNoUsar('TI000020', 'SUCURSAL ACARIGUA /NO USAR/', Icons.store,
      Color(0xffE66B24)),
  belloMonte('TI00003', 'Sucursal Bello Monte', Icons.store, Color(0xff502557)),
  boleita('TI00004', 'Sucursal Boleita', Icons.store, Color(0xff5944B4)),
  barquisimeto(
      'TI00005', 'Sucursal Barquisimeto', Icons.store, Color(0xff15C993)),
  maracay('TI00006', 'Sucursal Maracay', Icons.store, Color(0xff15C993)),
  carrizal('TI00007', 'Sucursal Carrizal', Icons.store, Color(0xff3191E0)),
  lecheria('TI00008', 'Sucursal Lechería', Icons.store, Color(0xffE03183)),
  puertoOrdaz(
      'TI00009', 'Sucursal Puerto Ordaz', Icons.store, Color(0xff8A8CE9)),
  sanDiego('TI00010', 'Agencia San Diego', Icons.store, Color(0xffE66B24)),
  centroValencia(
      'TI00011', 'Agencia Centro Valencia', Icons.store, Color(0xff502557)),
  elParaiso('TI00012', 'Sucursal El Paraiso', Icons.store, Color(0xff5944B4)),
  chacao('TI00013', 'Sucursal Chacao', Icons.store, Color(0xff15C993)),
  maracaibo('TI00014', 'Sucursal Maracaibo', Icons.store, Color(0xff15C993)),
  puertoCabello(
      'TI00015', 'Agencia Puerto Cabello', Icons.store, Color(0xff3191E0)),
  laTrinidad('TI00016', 'Sucursal La Trinidad', Icons.store, Color(0xffE03183)),
  online('TI00017', 'Agencia Online', Icons.store, Color(0xff8A8CE9)),
  elRecreo('TI00019', 'Sucursal El Recreo', Icons.store, Color(0xffE66B24)),
  acariguaAraure(
      'TI00020', 'Sucursal Acarigua-Araure', Icons.store, Color(0xff502557)),
  valleLaPascua(
      'TI00021', 'Sucursal Valle La Pascua', Icons.store, Color(0xff5944B4)),
  maturin('TI00022', 'Sucursal Maturin', Icons.store, Color(0xff15C993)),
  elTigre('TI00023', 'Sucursal El Tigre', Icons.store, Color(0xff15C993)),
  guacara('TI00024', 'Agencia Guacara', Icons.store, Color(0xff3191E0)),
  porlamar('TI00025', 'Sucursal Porlamar', Icons.store, Color(0xffE03183)),
  barquisimetoCentro('TI00026', 'Sucursal Barquisimeto Centro', Icons.store,
      Color(0xff8A8CE9)),
  maracayCentro(
      'TI00027', 'Sucursal Maracay Centro', Icons.store, Color(0xffE66B24)),
  puertoLaCruzCentro('TI00028', 'Sucursal Puerto La Cruz Centro', Icons.store,
      Color(0xff502557)),
  sanFelipe('TI00029', 'Sucursal San Felipe', Icons.store, Color(0xff5944B4)),
  sanCristobal(
      'TI00031', 'Sucursal San Cristobal', Icons.store, Color(0xff15C993)),
  sanMartin('TI00035', 'Sucursal San Martin', Icons.store, Color(0xff15C993)),
  valera('TI00037', 'Sucursal Valera', Icons.store, Color(0xff3191E0)),
  laLimpia('TI00033', 'Sucursal La Limpia', Icons.store, Color(0xffE03183)),
  branger('TI00038', 'Agencia Branger', Icons.store, Color(0xff8A8CE9)),
  sanBernardino(
      'TI00036', 'Sucursal San Bernardino', Icons.store, Color(0xffE66B24));

  final String code;
  final String name;
  final IconData icon;
  final Color color;

  const Branch(this.code, this.name, this.icon, this.color);

  static Branch fromCode(String code) {
    return Branch.values.firstWhere(
      (branch) => branch.code == code,
      orElse: () => Branch.casaCentral,
    );
  }

  static Branch fromName(String name) {
    return Branch.values.firstWhere(
      (branch) => branch.name.toLowerCase() == name.toLowerCase(),
      orElse: () => Branch.casaCentral,
    );
  }
}
