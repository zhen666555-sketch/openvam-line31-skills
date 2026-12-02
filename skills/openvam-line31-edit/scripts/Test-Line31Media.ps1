#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [ValidatePattern('^[A-Za-z0-9]+$')] [string]$TaskId,
    [Parameter(Mandatory)] [string]$Video,
    [Parameter(Mandatory)] [string]$Cover,
    [switch]$Decode,
    [switch]$ReportOnly
)

$ErrorActionPreference = 'Stop'
$ffprobe = (Get-Command ffprobe -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source

function Get-MediaFile([string]$Path, [string]$ExpectedName) {
    $file = Get-Item -LiteralPath $Path
    if ($file -isnot [IO.FileInfo] -or $file.Length -eq 0 -or
        ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $file.Name -cne $ExpectedName) {
        throw "需要与任务 ID 对应的普通非空文件 $ExpectedName"
    }
    $file
}

function Get-MediaInfo([IO.FileInfo]$File) {
    $entries = 'format=format_name,duration:stream=index,codec_type,codec_name,width,height,duration:stream_disposition=attached_pic:stream_side_data=rotation'
    $json = & $ffprobe -v error -show_entries $entries -of json $File.FullName
    if ($LASTEXITCODE -ne 0) {
        throw "ffprobe 无法读取 $($File.Name)"
    }
    ($json -join "`n") | ConvertFrom-Json
}

function Get-FiniteSeconds([string]$Text) {
    $seconds = 0.0
    if ([double]::TryParse($Text, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$seconds) -and
        [double]::IsFinite($seconds) -and $seconds -gt 0) {
        $seconds
    }
}

$videoFile = Get-MediaFile $Video "$TaskId.mp4"
$coverFile = Get-MediaFile $Cover "$TaskId-cover.jpg"
$videoInfo = Get-MediaInfo $videoFile
$coverInfo = Get-MediaInfo $coverFile
$videoStreams = @($videoInfo.streams | Where-Object { $_.codec_type -eq 'video' -and $_.disposition.attached_pic -ne 1 })
$audioStreams = @($videoInfo.streams | Where-Object codec_type -eq 'audio')
$coverStreams = @($coverInfo.streams | Where-Object codec_type -eq 'video')

if ($videoStreams.Count -ne 1 -or ($videoInfo.format.format_name -split ',') -notcontains 'mp4') {
    throw "需要含一个主画面流的 MP4 $($videoFile.Name)"
}
if ($coverStreams.Count -ne 1 -or $coverStreams[0].codec_name -ne 'mjpeg' -or
    $coverInfo.format.format_name -notin @('jpeg_pipe', 'image2')) {
    throw "封面应是可读的 JPEG $($coverFile.Name)"
}

$picture = $videoStreams[0]
$width = [int]$picture.width
$height = [int]$picture.height
$rotation = $picture.side_data_list | Where-Object { $null -ne $_.rotation } | Select-Object -First 1
if ($rotation -and [Math]::Abs([int]$rotation.rotation) % 180 -eq 90) {
    $width, $height = $height, $width
}
$coverWidth = [int]$coverStreams[0].width
$coverHeight = [int]$coverStreams[0].height
$videoSeconds = Get-FiniteSeconds $picture.duration
$containerSeconds = Get-FiniteSeconds $videoInfo.format.duration
if ($null -eq $videoSeconds) { $videoSeconds = $containerSeconds }
if ([Math]::Min($width, $height) -le 0 -or [Math]::Min($coverWidth, $coverHeight) -le 0 -or $null -eq $videoSeconds) {
    throw "无法确认成片或封面的有效规格 $TaskId"
}

$shortEdge = [Math]::Min($width, $height)
$usualSpecs = $shortEdge -ge 720 -and $videoSeconds -ge 30 -and $audioStreams.Count -gt 0
if (!$ReportOnly -and !$usualSpecs) {
    throw "常规规格需短边至少 720、视频至少 30 秒且含音轨。本次为 ${shortEdge}px、${videoSeconds}s、$($audioStreams.Count) 条音轨"
}

if ($Decode) {
    $ffmpeg = (Get-Command ffmpeg -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
    & $ffmpeg -v error -xerror -nostdin -i $videoFile.FullName -map "0:$($picture.index)" -map '0:a?' -f null '-'
    if ($LASTEXITCODE -ne 0) { throw "成片解码失败 $($videoFile.Name)" }
    & $ffmpeg -v error -xerror -nostdin -i $coverFile.FullName -f null '-'
    if ($LASTEXITCODE -ne 0) { throw "封面解码失败 $($coverFile.Name)" }
}

[pscustomobject]@{
    TaskId = $TaskId
    Video = $videoFile.FullName
    Cover = $coverFile.FullName
    VideoSize = "${width}x${height}"
    CoverSize = "${coverWidth}x${coverHeight}"
    CoverMatchesAspect = ($width * $coverHeight -eq $height * $coverWidth)
    VideoSeconds = $videoSeconds
    ContainerSeconds = $containerSeconds
    AudioStreams = $audioStreams.Count
    MeetsUsualSpecs = $usualSpecs
    FullDecodeChecked = [bool]$Decode
    VideoSHA256 = (Get-FileHash -LiteralPath $videoFile.FullName -Algorithm SHA256).Hash
    CoverSHA256 = (Get-FileHash -LiteralPath $coverFile.FullName -Algorithm SHA256).Hash
}
