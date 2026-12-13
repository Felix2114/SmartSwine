# SmartSwine

Aplicación Flutter para el análisis de cerdos y consultas sobre producción porcina.

## Chat porcino

La pestaña **Chat** usa un servicio de chat compatible con la API de Hugging Face. Para probarlo, crea un token con permiso de **Inference Providers** y guárdalo localmente en `.secrets/huggingface.json` con esta estructura:

```json
{"HF_ACCESS_TOKEN": "TU_TOKEN"}
```

El directorio `.secrets/` está excluido de Git. Ejecuta la aplicación con:

```sh
flutter run --dart-define-from-file=.secrets/huggingface.json
```

En VS Code también puedes iniciar la configuración **SmartSwine (chat local)** desde Ejecutar y depurar.

El endpoint por defecto es `https://router.huggingface.co/v1/chat/completions` y el modelo es `Qwen/Qwen3-30B-A3B-Instruct-2507:fastest`. La disponibilidad de los modelos depende de los proveedores habilitados. Para cambiar ambos valores:

```sh
flutter run --dart-define-from-file=.secrets/huggingface.json \
  --dart-define=HF_CHAT_ENDPOINT=https://TU_ENDPOINT/v1/chat/completions \
  --dart-define=HF_CHAT_MODEL=TU_MODELO
```

El endpoint debe usar HTTPS y aceptar solicitudes y respuestas de chat completions compatibles con OpenAI. Confirma que el modelo esté disponible en tu proveedor. Las claves S3 y la URL de buckets sirven para almacenamiento y no se usan para llamar al modelo.

Si el servicio responde con el error 402, revisa los créditos y la configuración de pago en [la facturación de Hugging Face](https://huggingface.co/settings/billing). Las solicitudes de inferencia pueden generar cargos.

**Seguridad:** `--dart-define-from-file` incorpora el token en la aplicación compilada, donde puede extraerse; úsalo únicamente para pruebas locales con un token limitado. Para distribuir la aplicación, usa un servidor propio autenticado que guarde el token de Hugging Face y limite el uso; no publiques tokens ni credenciales S3. El endpoint configurado recibe el token y los mensajes de la conversación.

El servicio clasifica cada consulta antes de contestarla y le indica al modelo que se limite a cerdos. Estas medidas pueden fallar y no garantizan una restricción perfecta. Se realizan hasta dos solicitudes de inferencia por mensaje, con el costo y la latencia correspondientes. El historial solo se mantiene mientras la pantalla de chat esté abierta y no se guarda en el dispositivo.

## Fotos y privacidad

Las fotos de las nuevas predicciones se guardan en Cloud Storage y sus datos en Firestore. Los registros antiguos no incluyen fotos. Las fotos son privadas al crearse; en **Historial → Compartir mis fotos**, cada usuario selecciona las que quiere mostrar a la comunidad. Al dejar de compartir, se borra la copia compartida. Otras personas pueden haber guardado una copia mientras tenían acceso. Si falla el borrado de un archivo o registro, la app muestra un error para que se vuelva a intentar.

El proyecto utiliza `firestore.rules`, `storage.rules` y `firestore.indexes.json`. Para aplicarlos al proyecto Firebase configurado, revisa que no se sustituyan reglas o índices necesarios para otras aplicaciones y ejecuta `firebase deploy --project smart-swine --only firestore:rules,firestore:indexes,storage`. Las reglas de Storage consultan Firestore y Firebase puede solicitar habilitar la conexión entre ambos servicios. El acceso web directo a las imágenes puede requerir configurar CORS en el bucket para los orígenes web permitidos. Storage y las consultas pueden generar cargos; revisa el plan y el uso de Firebase.

## Compilar Android

Para una prueba local: `flutter build apk --debug --dart-define-from-file=.secrets/huggingface.json`. El APK de prueba se genera en `build/app/outputs/flutter-apk/app-debug.apk` e incluye el token; no lo distribuyas.

Para publicar un APK de producción se requiere el archivo privado `android/key.properties` y el keystore original con el que se firmó la aplicación, si ya se distribuyó antes. Una aplicación distribuida también necesita un servidor propio para proteger el token de Hugging Face; un `--dart-define` no lo mantiene secreto.
