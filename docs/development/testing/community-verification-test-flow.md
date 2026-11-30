# Flujo de pruebas · verificación comunitaria (0.7.0)

Cubre OUR-167, OUR-168 y OUR-169 en el teléfono. Necesitas **tres cuentas**:
**Dueña** (con un negocio publicado), **Revisora** (fila en `public.reviewers`,
distinta de la dueña) y **Vecina** (cuenta con perfil completo). Para votar y
reportar sin esperar 3 días, baja temporalmente los umbrales (paso 0) y restáuralos
al terminar.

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
