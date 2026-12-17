# Audio parser fixtures

These are locally synthesized 800 Hz sine tones, no recordings or credentials.
Generate with FFmpeg:

    ffmpeg -fflags +bitexact -f lavfi -i 'sine=frequency=800:sample_rate=16000:duration=0.18' -flags:a +bitexact <options> <name>

| Name | Extra options |
| --- | --- |
| tone.flac | -metadata_header_padding 0 |
| tone.opus.ogg | -c:a libopus |
| tone.vorbis.ogg | -c:a libvorbis |
| tone.mp3, tone.aac, tone.m4a | none |
| tone.fragmented.m4a | -movflags +frag_keyframe+empty_moov |

WAV and DSF fixtures are synthesized in Dart in the tests. FFmpeg is only used
to create these compact fixtures, not required to run the tests or the app.
