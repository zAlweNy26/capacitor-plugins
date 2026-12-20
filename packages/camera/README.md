# Capacitor Plugin - Camera Info

Get the list of available cameras, their supported photo and video resolutions, and additional camera metadata.

Supported Android version: `26+`\
Supported iOS version: `16.0+`\
Supported Browsers: `All browsers (device enumeration only)`

## Install

```bash
npm install @danyalwe/capacitor-camera
npx cap sync
```

## Example

The following example demonstrates how to use the Camera Info plugin to access the device's cameras:

```ts
import { CameraInfo } from '@danyalwe/capacitor-camera'

// Get all cameras with their maximum supported resolutions
const { cameras } = await CameraInfo.getInfos()

for (const camera of cameras) {
  console.log(
    camera.id,
    camera.facing,
    camera.maxPhotoResolution,
    camera.maxVideoResolution,
    camera.photoResolutions,
    camera.videoResolutions,
    camera.flashAvailable,
    camera.maxZoom,
    camera.sensor,
  )
}
```

## Supported methods

| Name     | Android | iOS | Web |
| :------- | :------ | :-- | :-- |
| getInfos | ✅      | ✅  | ✅  |
| setTorch | ✅      | ✅  | ❌  |

## Platform notes

- Android queries `CameraManager` and `CameraCharacteristics` without requiring the `CAMERA` permission. Photo resolutions include both regular and high-resolution JPEG output sizes; video resolutions use the `MediaRecorder` output sizes with their maximum frame rates. Flash, zoom, stabilisation, HDR video, logical/physical camera grouping, and sensor/optics details are populated when the device exposes them.
- iOS uses `AVCaptureDevice.DiscoverySession` and inspects the device formats without starting a capture session or requiring camera permission. Photo resolutions use `supportedMaxPhotoDimensions` with a fallback to the format dimensions; video resolutions use the format dimensions with their maximum frame rates. Flash, torch, zoom range, stabilisation, HDR video, and constituent physical camera identifiers are included.
- `setTorch` uses `CameraManager.setTorchMode` on Android (no `CAMERA` permission) and `AVCaptureDevice` torch mode on iOS, at full brightness. It rejects with code `unavailable` when the camera has no torch, or on iOS while the torch is too hot, and with `failed` when the device refuses (for example, another app is using the camera). Web rejects with `UNIMPLEMENTED`.
- Web can only enumerate `videoinput` devices via `navigator.mediaDevices.enumerateDevices()`. Browsers do not expose supported camera resolutions or metadata without opening a stream, so web entries have `facing: 'unknown'` and omit the resolution and metadata fields.

## API

<docgen-index>

* [Interfaces](#interfaces)
* [Type Aliases](#type-aliases)

</docgen-index>

<docgen-api>
<!--Update the source file JSDoc comments and rerun docgen to update the docs below-->

Interface for the Camera Info plugin.

### Interfaces


#### CameraInfoResult

Interface for the result returned by the Camera Info plugin.

| Prop          | Type                        | Description                                  |
| ------------- | --------------------------- | -------------------------------------------- |
| **`cameras`** | <code>CameraDevice[]</code> | The list of cameras available on the device. |


#### CameraDevice

Represents a physical or logical camera exposed by the device.

| Prop                       | Type                                                                | Description                                                                  |
| -------------------------- | ------------------------------------------------------------------- | ---------------------------------------------------------------------------- |
| **`id`**                   | <code>string</code>                                                 | The platform-specific identifier of the camera.                              |
| **`facing`**               | <code><a href="#camerafacing">CameraFacing</a></code>               | The direction the camera faces.                                              |
| **`maxPhotoResolution`**   | <code><a href="#cameraresolution">CameraResolution</a></code>       | The maximum supported photo resolution.                                      |
| **`maxVideoResolution`**   | <code><a href="#cameraresolution">CameraResolution</a></code>       | The maximum supported video resolution.                                      |
| **`photoResolutions`**     | <code>CameraResolution[]</code>                                     | The supported photo resolutions, sorted from largest to smallest.            |
| **`videoResolutions`**     | <code>CameraVideoResolution[]</code>                                | The supported video resolutions, sorted from largest to smallest.            |
| **`flashAvailable`**       | <code>boolean</code>                                                | Whether the camera has a flash.                                              |
| **`torchAvailable`**       | <code>boolean</code>                                                | Whether the camera has a torch.                                              |
| **`minZoom`**              | <code>number</code>                                                 | The minimum supported zoom factor.                                           |
| **`maxZoom`**              | <code>number</code>                                                 | The maximum supported zoom factor.                                           |
| **`opticalStabilization`** | <code>boolean</code>                                                | Whether optical image stabilisation is supported.                            |
| **`videoStabilization`**   | <code>boolean</code>                                                | Whether video stabilisation is supported.                                    |
| **`videoHdr`**             | <code>boolean</code>                                                | Whether HDR video capture is supported.                                      |
| **`physicalCameraIds`**    | <code>string[]</code>                                               | The identifiers of the physical cameras backing a logical or virtual camera. |
| **`sensor`**               | <code><a href="#camerasensordetails">CameraSensorDetails</a></code> | Sensor and optics details. Only reported on Android.                         |


#### CameraResolution

Represents a resolution supported by a camera.

| Prop         | Type                | Description           |
| ------------ | ------------------- | --------------------- |
| **`width`**  | <code>number</code> | The width in pixels.  |
| **`height`** | <code>number</code> | The height in pixels. |


#### CameraVideoResolution

Represents a video resolution supported by a camera.

| Prop               | Type                | Description                                                                 |
| ------------------ | ------------------- | --------------------------------------------------------------------------- |
| **`maxFrameRate`** | <code>number</code> | The highest supported frame rate for this resolution, in frames per second. |


#### CameraSensorDetails

Represents sensor and optics details available on Android.

| Prop                           | Type                                                                | Description                                        |
| ------------------------------ | ------------------------------------------------------------------- | -------------------------------------------------- |
| **`physicalSizeMm`**           | <code>{ width: number; height: number; }</code>                     | The physical size of the sensor in millimetres.    |
| **`pixelArraySize`**           | <code><a href="#cameraresolution">CameraResolution</a></code>       | The pixel array size in pixels.                    |
| **`activeArraySize`**          | <code><a href="#cameraresolution">CameraResolution</a></code>       | The pre-correction active array size in pixels.    |
| **`orientationDegrees`**       | <code>number</code>                                                 | The sensor orientation in degrees.                 |
| **`focalLengthsMm`**           | <code>number[]</code>                                               | The available focal lengths in millimetres.        |
| **`apertures`**                | <code>number[]</code>                                               | The available aperture f-numbers.                  |
| **`minFocusDistanceDiopters`** | <code>number</code>                                                 | The minimum focus distance in dioptres.            |
| **`hardwareLevel`**            | <code><a href="#camerahardwarelevel">CameraHardwareLevel</a></code> | The supported hardware level.                      |
| **`capabilities`**             | <code><a href="#cameracapabilities">CameraCapabilities</a></code>   | The advanced capabilities supported by the camera. |


#### CameraCapabilities

Represents the advanced capabilities reported by a camera.

| Prop                 | Type                 | Description                                         |
| -------------------- | -------------------- | --------------------------------------------------- |
| **`manualSensor`**   | <code>boolean</code> | Whether manual sensor controls are supported.       |
| **`raw`**            | <code>boolean</code> | Whether RAW image capture is supported.             |
| **`depth`**          | <code>boolean</code> | Whether depth output is supported.                  |
| **`highResolution`** | <code>boolean</code> | Whether high-resolution output sizes are available. |


#### TorchOptions

Options for switching the torch of a camera.

| Prop          | Type                 | Description                                        |
| ------------- | -------------------- | -------------------------------------------------- |
| **`id`**      | <code>string</code>  | The `id` of the camera, as returned by `getInfos`. |
| **`enabled`** | <code>boolean</code> | Whether the torch should be on.                    |


### Type Aliases


#### CameraFacing

<code>'back' | 'front' | 'external' | 'unknown'</code>


#### CameraHardwareLevel

Represents the supported hardware level of a camera.

<code>'legacy' | 'limited' | 'full' | 'level_3' | 'external' | 'unknown'</code>

</docgen-api>
