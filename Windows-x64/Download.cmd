@echo off
setlocal
pushd "%~dp0" || exit /b 1
set "YF_SCRIPT=%~f0"
echo Yuzhoufeng - Windows x64
echo Keep this window open. Run again to resume interrupted downloads.
powershell.exe -NoLogo -NoProfile -Command "$ErrorActionPreference='Stop'; $expected='a23fd7f929381b5e3a7da7e4e79025da281d889c173f2502f7298f2cf37a5a46'; $target='Yuzhoufeng.exe'; $url='https://raw.githubusercontent.com/Dongyu2077/-/d51a578f1a63b771995951e944372b4847d7b822/Windows-x64/'; function Good($file,$sha){if(![IO.File]::Exists($file)){return $false}; $h=[Security.Cryptography.SHA256]::Create(); $f=[IO.File]::OpenRead($file); try{return [BitConverter]::ToString($h.ComputeHash($f)).Replace('-','') -eq $sha}finally{$f.Dispose();$h.Dispose()}}; if(Test-Path -LiteralPath $target){if(Good $target $expected){exit 0};throw 'A different Yuzhoufeng.exe exists. Choose an empty folder.'}; $list=@(Get-Content -LiteralPath $env:YF_SCRIPT | Where-Object {$_ -like 'rem *.part *'}); if($list.Count -ne 90){throw 'Incomplete download script'}; $dir='.Yuzhoufeng-933f75b'; [void][IO.Directory]::CreateDirectory($dir); [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; $web=New-Object Net.WebClient; $n=0; $paths=@(); foreach($line in $list){$n++; $dummy,$name,$sum=$line.Split(' '); Write-Host ('['+$n+'/'+$list.Count+'] '+$name); if(Good $name $sum){$paths+=$name;continue}; $part=Join-Path $dir $name; $paths+=$part; if(Good $part $sum){continue}; for($k=1;$k -le 4;$k++){try{$web.DownloadFile($url+$name,$part); if(!(Good $part $sum)){throw 'Checksum mismatch'};break}catch{if($k -eq 4){throw};Start-Sleep -Seconds 3}}}; $web.Dispose(); Write-Host 'Joining and verifying the game...'; $tmp=Join-Path $dir 'game.tmp'; $dst=[IO.File]::Create($tmp); try{foreach($p in $paths){$src=[IO.File]::OpenRead($p);try{$src.CopyTo($dst)}finally{$src.Dispose()}}}finally{$dst.Dispose()}; if(!(Good $tmp $expected)){throw 'Final SHA-256 check failed'}; [IO.File]::Move($tmp,$target); foreach($p in $paths){if($p.StartsWith($dir+'\')){[IO.File]::Delete($p)}}; if(![IO.Directory]::GetFileSystemEntries($dir).Length){[IO.Directory]::Delete($dir)}"
if errorlevel 1 goto failed
echo Verified. Double-click Yuzhoufeng.exe to play.
popd
pause
exit /b 0
:failed
echo Download failed. Check your connection and free space, then run this file again.
popd
pause
exit /b 1

rem 001.part f59f7566a6aae6c566343a4ef285ad88033a545a245613775ebd7f5fb78c26ad
rem 002.part dab7ff1824bfee4b3eb64716c7e152531c574c2bdc39cf82974d57633ccdc40c
rem 003.part b77e91e5bd9502f35f1dfb3599a3de9b28da332c47a35fb1640af803ec9632a2
rem 004.part 8ab918251053e008e24a7410359e1c1c4397f1027fa094b9b632439cdbb74ab4
rem 005.part 028e318a721700b8c31bc38404d0a398d00f09ffb0892c0d32310190e953f5e6
rem 006.part 8da37c3b18df9f77280c8835cfb63ab5a155135662a6d98a02da3777db50c5fc
rem 007.part bf9e85e1a66f60921898d553ac3ab17fc9c050bfc965f724aabf8418dda9cd81
rem 008.part 741ede8b143eb46641232ba6deac9bec82b7bc43ca8f59f3e167e26d8dc44890
rem 009.part 3fe89786a832e8be1fcba80a29b1bf23f37634c99ac066ee40b0cfc5d78023fc
rem 010.part ab2d6b396d7e951fb782ff14acaf70a987b34e2ca04d0cb7abd3edabe8cca4e3
rem 011.part 97b24197a47a2492720124d463ad92964691991a723bf26b32a682da53cf5b64
rem 012.part 5640dd08d29d51c8797e48012aa36d7e771c20c84fbbab7d478da68eb89a1e8c
rem 013.part 049b5db14d27a5e1b0fc19e3438dbc9a3d8c5ab0d081d50cabc2bdbf493f8f97
rem 014.part 42b33b3849dbd05ca5d7431784fd174b2ef04430f66cd368a1b522bc91606b3b
rem 015.part cebf5147a9439e51fa4ac85e15ee54d2dd1aa6893342802ed5ff939cad300a28
rem 016.part b16b7f6f110bd4156eca3737803f8c5d4d421f17144032876d61f8bd7516f073
rem 017.part ffe74e6d13e7c6f7cb99b86b74c513d66c3e18217d5540ddd22668c55d5fe0d2
rem 018.part f57ee28d5684f576b21aaa2d378b1bd6c26181c9055513f6488b3edcf52b7c0f
rem 019.part b339fae089806389d0ea5d42bbeb751700a3d34540939d769e6a2db8dd454960
rem 020.part df3f619804a92fdb4057192dc43dd748ea778adc52bc498ce80524c014b81119
rem 021.part 5409094e664938c1f0ccdbb7c1b43e787fd9933a8a405e238f971b6c622d8125
rem 022.part 3e7077fd2f66d689e0cee6a7cf5b37bf2dca7c979af356d0a31cbc5c85605c7d
rem 023.part 2ecd2fd10a76acb4b5c71518039e56ea968f90e8c7614b8b1e6479cb3633052d
rem 024.part 5322fecfc92a5e3248a297a3df3eddfb9bd9049504272e4f572b87fa36d4b3bd
rem 025.part 607ccf695a7e167c2c81eca5e94437ecf2e9d2078494c288513f1bee1f2efd6e
rem 026.part 96a296d224f285c67bee93c30f8a309157f0daa35dc5b87e410b78630a09cfc7
rem 027.part 0bceec09b9a978042f280d01f404a1d5b12729ba68a50d16ecff4cb13b7b0a0e
rem 028.part 3e7077fd2f66d689e0cee6a7cf5b37bf2dca7c979af356d0a31cbc5c85605c7d
rem 029.part 8781f7ba6cff235deb5a31e71cebeee0508b1a3f3f19749bd5c03c305cb9a1d9
rem 030.part 15ec7bf0b50732b49f8228e07d24365338f9e3ab994b00af08e5a3bffe55fd8b
rem 031.part ae3bb4100e61fff78cde96e42767aa06e0022a2db4df2e46dd04178a69818756
rem 032.part 837885c8f8091aeaeb9ec3c3f85a6ff470a415e610b8ba3e49f9b33c9cf9d619
rem 033.part b6e91019a2e0e6dd2af16c37aa2d384749803ef8e28fd076cf593deab2bea775
rem 034.part 709e80c88487a2411e1ee4dfb9f22a861492d20c4765150c0c794abd70f8147c
rem 035.part 0e6e0b09f3dc1861ab3d7decc630ed8576f4708d4f891ba37ef6490a9df3b1a6
rem 036.part 71b6c1d53832f789a7f2435a7c629245fa3761ad8487775ebf4957330213a706
rem 037.part b4d1ba9334e6199880284dad4a6f8cd71ada600f4a6b27063c9806a77e848cbb
rem 038.part 709e80c88487a2411e1ee4dfb9f22a861492d20c4765150c0c794abd70f8147c
rem 039.part 0eae9a33d961279cabfa637f19387b7672a3ee442d48639519b5d291b4c51d97
rem 040.part c284944ffae9ed166a08a84cb89baa9f96136019d7eb701077f1796dff535f72
rem 041.part 0ffaaf7df49374cc8ff21f151964222da9bf027f340c4bbeb67785ef75447c84
rem 042.part 8855508aade16ec573d21e6a485dfd0a7624085c1a14b5ecdd6485de0c6839a4
rem 043.part 699fedf93b6c1181599142a90464fa85962b392a25d197674c5a000c8856159d
rem 044.part 6e340b9cffb37a989ca544e6bb780a2c78901d3fb33738768511a30617afa01d
rem 045.part eb952eb789b477683b6f5ad3ec6e070e5aa065deea2a0ae393e0abd963f466d9
rem 046.part 6e340b9cffb37a989ca544e6bb780a2c78901d3fb33738768511a30617afa01d
rem 047.part 016eb60ce488e6060d1f826ce81b8d0656d475c79abff13b196a81b7a813d94b
rem 048.part 15ec7bf0b50732b49f8228e07d24365338f9e3ab994b00af08e5a3bffe55fd8b
rem 049.part 636537f09319898bf1cbbb51a8d88f62445ea3f2fbb065445820dfbcd9441f1f
rem 050.part 71b6c1d53832f789a7f2435a7c629245fa3761ad8487775ebf4957330213a706
rem 051.part 40bd046b356a909174a32190fb2efc7b50b27e4f70c8928161a85c9e1d624fee
rem 052.part e7ecebbc590bc88b3761fa6cd03d749f87463dabb67021a5c6768c25ec68b3f2
rem 053.part 49c718cbe41cc2b91923ff0892279f82050f3a84c64f2614d5460bdd95d8b8a1
rem 054.part 96a296d224f285c67bee93c30f8a309157f0daa35dc5b87e410b78630a09cfc7
rem 055.part d0fcb4c7d07ea4c08cce568e22f608fbb0ecabbe5e5955dd1b683215481b6276
rem 056.part dd46c3eebb1884ff3b5258c0a2fc9398e560a29e0780d4b53869b6254aa46a96
rem 057.part 61d060e203d27dde1a80f6c4e493c35741d10198018299713d4dbbb9c2dffe90
rem 058.part 6e340b9cffb37a989ca544e6bb780a2c78901d3fb33738768511a30617afa01d
rem 059.part caf867e50ba6800439637cf730b6de0d30bd5ebe24f5c69300d67c90cf46d6b0
rem 060.part b0f66adc83641586656866813fd9dd0b8ebb63796075661ba45d1aa8089e1d44
rem 061.part dc9d790415a43f1a50633e07a0e95a7a851392b040effd7f0524d013e73f2a9f
rem 062.part 3e7077fd2f66d689e0cee6a7cf5b37bf2dca7c979af356d0a31cbc5c85605c7d
rem 063.part bdec126a512c2bf5be185cce1269f37e186c6422dab9021c0b048dc58f5cdeee
rem 064.part 7706f2f1133fff52b69f244337e705c73af0496d760747f8b10269ea36fbc29a
rem 065.part 110213ccc6408d154219b555a17f02a3f2e67e7d5a22d96258e73014d5456cf7
rem 066.part e7ecebbc590bc88b3761fa6cd03d749f87463dabb67021a5c6768c25ec68b3f2
rem 067.part 42285b0f1cbb70b9a8d1272d8e14b0ff5e651b872ee5dbcd888303a6d8b56834
rem 068.part 8855508aade16ec573d21e6a485dfd0a7624085c1a14b5ecdd6485de0c6839a4
rem 069.part ac318e5ca56b2c57bccb35781ea9c1dce55bc6118e47b6b80155a4d88748b62e
rem 070.part 15ec7bf0b50732b49f8228e07d24365338f9e3ab994b00af08e5a3bffe55fd8b
rem 071.part 5b72385fc88e055d204b3f6f83f9e99479727bcf327d0c0e7979eb640b316a7a
rem 072.part e7ecebbc590bc88b3761fa6cd03d749f87463dabb67021a5c6768c25ec68b3f2
rem 073.part 729846fce72666b97a4b07a6451d2075417a31aedab04cdbe39a4473e5f475be
rem 074.part 71b6c1d53832f789a7f2435a7c629245fa3761ad8487775ebf4957330213a706
rem 075.part 3d7bbe23f732210b3f32abb3fd74dea61f27cc8acbdef139f5bafd6b6c2500ee
rem 076.part 5322fecfc92a5e3248a297a3df3eddfb9bd9049504272e4f572b87fa36d4b3bd
rem 077.part 9c31cd52f7b60976614b603f6935281d4429a3b57bcdbb95d324e480ae85f2ed
rem 078.part 15ec7bf0b50732b49f8228e07d24365338f9e3ab994b00af08e5a3bffe55fd8b
rem 079.part d52e58518e0b53d13199caf35743a8231708a705b8b078fc70cebbc0e0b5befc
rem 080.part af5570f5a1810b7af78caf4bc70a660f0df51e42baf91d4de5b2328de0e83dfc
rem 081.part 35c60ae89e95f7ae3a9c8bee7a9b92a7bb64b77463df46243137095c97ca2678
rem 082.part 6e340b9cffb37a989ca544e6bb780a2c78901d3fb33738768511a30617afa01d
rem 083.part cb0d81db6b0cb1e2b808e5e5db3f85fcfc28e79f8f915e42c2765eaad26d0561
rem 084.part b0f66adc83641586656866813fd9dd0b8ebb63796075661ba45d1aa8089e1d44
rem 085.part 4d08e215c30868138e1cc29475d6022b3959a4b0321a509ad989cd870f131ead
rem 086.part 96a296d224f285c67bee93c30f8a309157f0daa35dc5b87e410b78630a09cfc7
rem 087.part 604152d2d1708205eab98719846edee5c0cb639060a16a49f89a957a748669ef
rem 088.part 15ec7bf0b50732b49f8228e07d24365338f9e3ab994b00af08e5a3bffe55fd8b
rem 089.part ac62f900546605fec2ce9259f31150ede6840d55defe035aea8384feb39fed19
rem 090.part 6fbe120228529fdcda55fc703943be5560edfe70ae4bc848cb197cdce3fa1b1c
