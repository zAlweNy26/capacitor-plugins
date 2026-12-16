export type CameraFacing = 'back' | 'front' | 'external' | 'unknown';

/**
 * Represents a resolution supported by a camera.
 */
export interface CameraResolution {
  /**
   * The width in pixels.
   */
  width: number;
  /**
   * The height in pixels.
   */
  height: number;
}

/**
 * Represents a video resolution supported by a camera.
 */
export interface CameraVideoResolution extends CameraResolution {
  /**
   * The highest supported frame rate for this resolution, in frames per second.
   */
  maxFrameRate?: number;
}

/**
 * Represents the supported hardware level of a camera.
 */
export type CameraHardwareLevel = 'legacy' | 'limited' | 'full' | 'level_3' | 'external' | 'unknown';

/**
 * Represents the advanced capabilities reported by a camera.
 */
export interface CameraCapabilities {
  /**
   * Whether manual sensor controls are supported.
   */
  manualSensor?: boolean;
  /**
   * Whether RAW image capture is supported.
   */
  raw?: boolean;
  /**
   * Whether depth output is supported.
   */
  depth?: boolean;
  /**
   * Whether high-resolution output sizes are available.
   */
  highResolution?: boolean;
}

/**
 * Represents sensor and optics details available on Android.
 */
export interface CameraSensorDetails {
  /**
   * The physical size of the sensor in millimetres.
   */
  physicalSizeMm?: {
    width: number;
    height: number;
  };
  /**
   * The pixel array size in pixels.
   */
  pixelArraySize?: CameraResolution;
  /**
   * The pre-correction active array size in pixels.
   */
  activeArraySize?: CameraResolution;
  /**
   * The sensor orientation in degrees.
   */
  orientationDegrees?: number;
  /**
   * The available focal lengths in millimetres.
   */
  focalLengthsMm?: number[];
  /**
   * The available aperture f-numbers.
   */
  apertures?: number[];
  /**
   * The minimum focus distance in dioptres.
   */
  minFocusDistanceDiopters?: number;
  /**
   * The supported hardware level.
   */
  hardwareLevel?: CameraHardwareLevel;
  /**
   * The advanced capabilities supported by the camera.
   */
  capabilities?: CameraCapabilities;
}

/**
 * Represents a physical or logical camera exposed by the device.
 */
export interface CameraDevice {
  /**
   * The platform-specific identifier of the camera.
   */
  id: string;
  /**
   * The direction the camera faces.
   */
  facing: CameraFacing;
  /**
   * The maximum supported photo resolution.
   */
  maxPhotoResolution?: CameraResolution;
  /**
   * The maximum supported video resolution.
   */
  maxVideoResolution?: CameraResolution;
  /**
   * The supported photo resolutions, sorted from largest to smallest.
   */
  photoResolutions?: CameraResolution[];
  /**
   * The supported video resolutions, sorted from largest to smallest.
   */
  videoResolutions?: CameraVideoResolution[];
  /**
   * Whether the camera has a flash.
   */
  flashAvailable?: boolean;
  /**
   * Whether the camera has a torch.
   */
  torchAvailable?: boolean;
  /**
   * The minimum supported zoom factor.
   */
  minZoom?: number;
  /**
   * The maximum supported zoom factor.
   */
  maxZoom?: number;
  /**
   * Whether optical image stabilisation is supported.
   */
  opticalStabilization?: boolean;
  /**
   * Whether video stabilisation is supported.
   */
  videoStabilization?: boolean;
  /**
   * Whether HDR video capture is supported.
   */
  videoHdr?: boolean;
  /**
   * The identifiers of the physical cameras backing a logical or virtual camera.
   */
  physicalCameraIds?: string[];
  /**
   * Sensor and optics details. Only reported on Android.
   */
  sensor?: CameraSensorDetails;
}

/**
 * Interface for the result returned by the Camera Info plugin.
 */
export interface CameraInfoResult {
  /**
   * The list of cameras available on the device.
   */
  cameras: CameraDevice[];
}

/**
 * Interface for the Camera Info plugin.
 */
export interface CameraInfoPlugin {
  /**
   * Get the list of available cameras with their supported resolutions and metadata.
   *
   * @returns {Promise<CameraInfoResult>} A promise that resolves with the available cameras.
   */
  getInfos: () => Promise<CameraInfoResult>;
}
