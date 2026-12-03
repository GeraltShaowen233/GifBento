# Interactive segmentation model

`interactive_segmentation.task` is the Magic Touch INT8 interactive
segmentation model used by the Android-only phase 3.1 prototype.

- Source: https://storage.googleapis.com/mediapipe-models/interactive_segmenter_v2/magic_touch/int8/1/interactive_segmentation.task
- Size: 30,525,312 bytes
- Runtime: MediaPipe Tasks Vision for Android

This prototype validates point-guided segmentation on a single decoded GIF
frame. It does not yet track the mask across frames or export a cut-out GIF.
