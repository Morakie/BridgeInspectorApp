Add-Type -AssemblyName System.Speech; $s=New-Object System.Speech.Synthesis.SpeechSynthesizer
$f=New-Object System.Speech.AudioFormat.SpeechAudioFormatInfo(48000,[System.Speech.AudioFormat.AudioBitsPerSample]::Sixteen,[System.Speech.AudioFormat.AudioChannel]::Mono)
$s.SetOutputToWaveFile("$pwd\mic.wav",$f); $s.Speak("Starting with the roof. There were three cracked tiles on the south side above the garage. The water heater is a Bradford White, fifty gallon, and there are no seismic straps. In the hall bathroom the P trap is leaking."); $s.SetOutputToNull()
$s.SetOutputToWaveFile("$pwd\phone.wav",$f); $s.Speak("In the kitchen the disposal was jammed. The left front burner did not light. The G F C I outlet did not trip. The furnace is a Goodman from two thousand twelve and the filter was dirty."); $s.SetOutputToNull()
$s.SetOutputToWaveFile("$pwd\long.wav",$f); $s.Speak((Get-Content test\long.txt -Raw)); $s.SetOutputToNull()
