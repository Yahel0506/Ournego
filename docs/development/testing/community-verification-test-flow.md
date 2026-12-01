# Flujo de pruebas · verificación comunitaria (0.7.0)

Cubre OUR-167, OUR-168 y OUR-169 en el teléfono. Necesitas **tres cuentas**:
**Dueña** (con un negocio publicado), **Revisora** (fila en `public.reviewers`,
distinta de la dueña) y **Vecina** (cuenta con perfil completo). Para votar y
reportar sin esperar 3 días, baja temporalmente los umbrales (paso 0) y restáuralos
al terminar.

## Atajo: cuentas y negocios de prueba en el panel de debug

Sin cuentas reales ni SQL: en la app debug, abre el panel (menú de perfil) y usa
la sección **Cuentas y negocios de prueba**.

- **Mostrar 5 negocios de prueba en el mapa** los pone junto a los reales
  (Ciudad Guzmán). Existen solo en memoria y se reinician al cerrar la app.
- **Cuenta**: Dueño (eliges de cuál de los 5), Administrador (2 cuentas) o Vecino
  (5 cuentas). Cada cuenta guarda sus propias respuestas, reportes y favoritos, así
  que con 5 vecinos distintos se llega a la verificación o al ocultamiento sin
  botones de ayuda. Cualquier cuenta puede reportar los negocios de prueba que no
  son suyos. Al elegirla, la
  app se comporta como si hubieras iniciado sesión con ella; «Cerrar sesión»
  vuelve a tu cuenta real. Las pantallas son las reales; la regla de confianza es
  la de producción (5 confirmaciones, 7 días, 3 reportes ocultan).
- **Mundo de prueba**: «Avanzar 7 días», «Restablecer mundo» y, por negocio,
  «+1 confirma», «+1 no existe», «+1 reporte» y «Señal de anillo» simulan a otros
  vecinos.

Los 5 negocios: 1 Panadería La Nueva (nuevo, 0/5), 2 Taquería El Cerro (4/5,
una confirmación la verifica), 3 Ferretería Don Beto (verificado), 4 Papelería
Aurora (oculto por 3 reportes, se puede apelar) y 5 Cafetería Los Arcos
(verificación pausada por anillo de votos). Con esto se cubren los pasos 1 a 3
sin tocar el servidor. Cada negocio trae 3 fotos aleatorias generadas en el
dispositivo; como Dueño puedes subir y borrar fotos, reordenarlas y editar nombre,
descripción, ubicación, categoría, teléfono y horario: todo queda en memoria y se
vuelve a la versión inicial al cerrar la app o con «Restablecer mundo».

## 0. Preparar umbrales de prueba (SQL editor de Supabase)

```sql
update private.trust_settings
   set voter_min_age = interval '0', confirmation_days = 2,
       confirmation_window = interval '0', report_threshold = 2;
```

Restaurar al terminar:

```sql
update private.trust_settings
   set voter_min_age = interval '3 days', confirmation_days = 5,
       confirmation_window = interval '7 days', report_threshold = 3;
```

## 1. Palomita, «Nuevo» y progreso (OUR-167)

1. Como **Dueña**, abre el panel: el negocio publicado muestra la tarjeta
   «Confirmación de la comunidad» con «0 de 2 confirmaciones» (sin palomita).
2. Como **Vecina**, abre la ficha del negocio en el mapa: junto al nombre aparece la
   etiqueta neutra «Nuevo» (si se publicó hace menos de 14 días) y la tarjeta
   «¿Conoces este negocio?». Responde «Sí, lo conozco».
3. Repite con otra cuenta que no sea la dueña (la regla pide 2 cuentas distintas).
4. Como **Dueña**: el panel muestra la palomita junto al nombre y desaparece la
   tarjeta de progreso. En la ficha, la etiqueta «Nuevo» ya no aparece.
5. Toca la palomita: el texto explica que **no** acredita la propiedad. Con
   TalkBack el elemento se lee «Negocio confirmado por la comunidad».
6. Los marcadores del mapa **no** muestran la palomita.

## 2. Reportes, ocultamiento y apelación (OUR-168)

1. Con 2 cuentas distintas a la dueña, reporta el negocio con «No existe / es falso»
   (menú ⋯ de la ficha). El negocio desaparece del mapa para todas las personas.
2. Como **Dueña**, el panel muestra «En revisión» con el motivo y el botón
   **Pedir revisión**. Tócalo: queda el mensaje «Pediste revisión el …».
3. Como **Revisora**: Moderación → pestaña **Reportes**. El caso aparece primero con
   la marca «Apelación», los motivos, notas y «2 personas».
4. **Descartar**: el negocio vuelve al mapa y los reportes se descartan. Repite el
   ocultamiento y usa **Confirmar y retirar** (pide motivo): la Dueña ve «Retirado» con
   ese motivo.
5. Con un reporte «Cerró definitivamente» (no oculta): la Dueña ve «Reportes por
   revisar» con el conteo; la Revisora lo ve en Reportes y puede descartarlo.
6. La Revisora no puede resolver los reportes de su propio negocio (botones
   deshabilitados).
7. Historial (botón en la tarjeta): se ven «Palomita otorgada», «La dueña pidió
   revisión», «Reportes descartados», etc., sin códigos técnicos.

## 3. Abuso y métricas (OUR-169)

1. Con `confirmation_days = 2` baja `ring_min_confirmations` a 2 y confirma desde 2
   cuentas creadas el mismo día: el negocio queda sin palomita y aparece en Reportes con
   «Posible anillo de votos». **Liberar pausa** o **Mantener pausa** quedan en el historial.
   (Restaurar: `update private.trust_settings set ring_min_confirmations = 5;`)
2. Métricas: la función es solo para revisoras; en el editor SQL suplanta su sesión:

```sql
begin;
select set_config('request.jwt.claim.sub', '<id de la revisora>', true);
set local role authenticated;
select public.get_trust_metrics();
rollback;
```

Al terminar, ejecuta el SQL de restauración del paso 0.
