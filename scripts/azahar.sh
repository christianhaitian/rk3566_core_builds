#!/bin/bash

##################################################################
# Created by Christian Haitian for use to easily update          #
# various standalone emulators, libretro cores, and other        #
# various programs for the RK3566 platform for various Linux     #
# based distributions.                                           #
# See the LICENSE.md file at the top-level directory of this     #
# repository.                                                    #
##################################################################

cur_wd="$PWD"
bitness="$(getconf LONG_BIT)"
# Azahar 2126.2 with GammaOS's azahar-nano changes (patches/azahar-patch-000,
# from GammaOSNextDistribution-14 8d68e5ecaab, made on 2126.1.2 and rebased
# onto 2126.2's run loop), and ours on top (001 layout, 002-005 to build and run them here, 006-008
# what azahar-nano has on GammaOS from its Android build and its frontend,
# and the layout's buffer at the panel's size). 009 is GammaOS's three
# azahar-nano commits of 2026-10-20 after 8d68e5ecaab (frame pacing, right-eye
# skip), 010 upstream's SIMD texture codec (9ee6bc70f); the profile was made
# before them and still fits (same fps). 011 moves the screen swap from L3, the
# switch under the RG52 Mini's left stick, to the Back key. 012 streams the save
# states RetroArch makes through zstd and makes one per frame (a save 1.4 s
# instead of about 27). 013 turns GammaOS's stereo switches on for Castlevania:
# Lords of Shadow - Mirror of Fate and leaves out texture copies out of the right
# eye's target, never drawn with them (its intro: 9 fps before, 20 after). 014
# makes the two switches core options, at Auto on for the titles that need them.
# 015 is GammaOS's e842af2339c: an offscreen draw is never left out while its
# pipeline compiles (a texture composed once stayed wrong with a cold cache).
# 016 makes realtime audio a core option (on by default); 017 gives RetroArch's cheat
# menu the cheats of a folder shared with GammaOS (ROMs/cheats/3ds/azahar) and its
# database. 018 starts GammaOS's GPU timer (timestamps around every pass) only when
# asked for, not in every game (Castlevania 50.1 -> 48.7 ms a frame on libmali).
# 019 is GammaOS's 1feeb9c2d16: a framebuffer the cache drops is destroyed once
# the GPU is done with it, not while a queued render pass still uses it
# (Monster Hunter 3 Ultimate crashed in the driver). 020 is GammaOS's e62a0042457: the
# right eye disabler tells the eyes apart by framebuffer, so Castlevania's intro and
# cutscenes no longer flicker; with stereo_skip on, the right transfer goes on to the
# rasterizer, which learns the right eye's target from it. 021-026 are upstream master's
# after 2126.2: the vertex shader JIT's masked writes (847d329ee), zero-area render passes
# skipped (d260a99e2, 4034f6c16), null descriptors for null surfaces (7e77ca648), shadows in
# the SPIR-V fragment shader generator (56d991979; it changes the shader cache's key, so
# every game compiles its shaders once more) and nearest-neighbour scaling blits (d433dfded).
# 027 loads the disk shader cache on a thread, with RetroArch's progress message meanwhile.
# 028 makes the texture upload ring 128 MiB, not 512: Mali's kernel driver backs all of it
# with RAM that cannot be swapped, and RetroArch takes about 345 MB less with it.
# 029 makes an RGBA8 surface whose storage 000 defers without storage usage at all: the
# format's traits carried it, so libmali did not compress Azahar's colour targets (AFBC).
# 2026-11-26 (dArkOS 1.13, the owner took every upstream update): on 2127.0.1. The series was
# rebased with git (each patch a commit on 2126.2, rebased onto 2127.0.1). 010 and 021-026 are
# upstream there and gone. 000's conflicts: 2127's MSAA beside GammaOS's render pass slots and
# deferred clears (masked clears stay 1x, an MSAA clear is never folded), its min/max blend
# emulation inside GammaOS's ResolveBlend (not on the uber/baked shaders, which do not emulate
# it), its framebuffer address checks beside GammaOS's GPU worker, its PositionOutput with
# GammaOS's vertex depth after it. Note 2127 relicensed files to GPLv3. 035 is 000's code on
# 2127's API where the merge had no conflict to show it: GPU::Execute returns a Result,
# VirtualToPhysicalAddress takes a size, ScaleUp a sample count, images their samples.
# 2026-12-17 (for 1.14): 037-048 are GammaOS 1.5.1's fixes in azahar-nano 1.0.9 after 000,
# taken one by one, and one of ours (040): 037 the vertex shader's DPH and DPHI take w = 1
# without the exact multiply too, 038 a shadow coordinate that is not a number lies outside the
# texture, 039 a Vulkan handle moved over another frees the other's image (retired images
# leaked), 040 the libretro Vulkan instance takes EDS2, EDS3 and dynamic vertex input only when
# the device RetroArch negotiated has them, 041 the blank camera is grey, 042 the texture upload
# ring is 32 MiB (128 with replacement textures; Mali pins all of it in RAM), 043 a finished
# command buffer gives its memory back, 044 a shadow map unit holding a texture of another
# format gets the empty map, not an assert (Captain Toad), 045 dynarmic: a coprocessor
# instruction with no handler raises UndefinedInstruction, 046 the JIT warm-up lists are named
# by a hash of the title's code too (a list made for another version of the game is not taken;
# 1.13's lists are learned once more), 047 a damaged config save is formatted again, 048 a
# shader disk cache whose last entry was cut off is trimmed to its whole entries. With 1.13's
# profile: the same fps as 1.13 on Castlevania, Luigi's Mansion, Super Mario 3D Land and Sonic
# Generations (RG52 Mini, 2026-12-17).
# 036 (2026-12-17, for 1.14) is rfandango's b6b716b9e4 from llj503's tree: the ARM64 shader JIT kept
# its return addresses below the stack pointer (post-indexed stores at -16), where they could be
# overwritten before CALL, EX2 or LG2 returned. The same fps and CPU on the four games, no new crash.
# 2026-12-17 (for 1.14, the owner: if not worse, with a new profile): on 2127.1.1. The series ported
# (each patch's header says how): 000 undoes upstream's new right eye disabler (5f885223e), which
# GammaOS's code and 009, 013, 014 and 020 do not fit, and keeps 2127.0.1's; 034 now also leaves
# VK_EXT_robustness2 off the device the core makes for RetroArch, which 2127.1.1 (aee5fcfcf) gave
# null descriptors: every game crashed at its start in libmali without that. Against 2127.0.1 with
# 036, both warm: Castlevania 58.7-59.5 against 55.1-58.9 (only the first seconds differ, shaders),
# Luigi's Mansion, Super Mario 3D Land and Sonic Generations 60 against 60, the same CPU.
# 2026-12-18 (for 1.14, the owner: NCE goes in): 049-052 and 054 run the game's ARM code on the CPU itself (NCE),
# gammaosnext's in-process mode of GammaOS's azahar-nano for the RG52 Mini. The kernel's PR_RG52_NCE prctl
# (kernel_rk3562 71bd6f158, d2c382c93) runs the guest in AArch32 user mode inside the emulation thread;
# without it the recompiler runs as before. 049 the native execution (the guest's pages viewed in the
# low 4 GiB, its clock reads answered in the guest), 050 the kernel's config and shared pages in the
# guest RAM, 051 system calls that change nothing answered between two runs of the guest, 052 the core
# option Native CPU Execution (NCE): Enabled (the default) or Disabled. 054 is gammaosnext's fix for the
# asynchronous GPU in mode 3 (interrupts raised at submit, the Mali default): a queued transfer's output
# pages in the guest RAM are held, every access through the slow path that waits for the GPU worker,
# until the job has run; the Luigi's Mansion remake's screen stayed black without it once the guest
# outran the worker, as it does under NCE. 053 (that remake without the asynchronous GPU) was dropped for
# it on 2026-12-19 (the owner).
# 2026-12-19: 055 keeps the right-eye skips from showing a left-out pass (Super Mario 3D Land's flat blue top screen
# for a few frames after a state load, more often under NCE; 112 blue frames in 25 loads before, none after) and
# resets them at a state load; 056 refuses states of an Azahar release that saves other data (2126.2 and older: an
# abort a moment after the load) instead of loading them misread; 057 keeps one cheat run event in the queue
# instead of one more per state load.
# RG52 Mini, malisx2, in the game from a state: Super Mario 3D Land with the frame limit off 122-125
# against 116-118 core frames a second; at 60 fps the same fps with RetroArch at 70% of a core against 81%.
# 2026-12-20: 060 is GammaOS's image pacing (azahar-nano 1.0.9), ported: under the asynchronous GPU a second
# image for the top screen in one refresh is told done at the next refresh, not at once. Castlevania: Lords of
# Shadow - Mirror of Fate drew two or three game frames in every refresh: 15.1 core frames a second from the
# owner's state before, 59.5 after (malisx2, NCE). The other games on the test card make such an image seldom
# or never and run as before.
# 066 (2026-12-20): the realtime audio (016) follows the frame time, and under RetroArch that included the wait
# of its audio write on a full buffer: longer frame, more sound, longer wait. After a state load or a stall the
# game sat at one or two ALSA periods a frame (43 or 21.5 fps) for seconds. The wait is measured around the audio
# callback and left out. Super Mario 3D Land after a state load: 12 s at 21-43 fps before, 2-3 s after; the
# Luigi's Mansion remake from the owner's state 56.3-56.7 against 49.1-53.4.
# 061 and 062 (2026-12-20) are GammaOS's (azahar-nano 1.0.9), ported: the idle rewind and the spin turns of
# the run loop (061), and for the asynchronous GPU the list interrupts its submit-time scan does not find, learned
# per list, with the idle guest waiting for a list that owes it an interrupt instead of letting the clock skip
# ahead (062). The Luigi's Mansion remake from the owner's state: 59.7 against 55.7-56.7 at the 60 fps limit, 82.5
# against 78.5 in fast forward; the gain is 062's. Where the GPU is the limit the emulated time now slows down
# instead of the game dropping to a third refresh a frame (Luigi's Mansion 2's title screen: 12.4 emulated
# refreshes a second against 17.9 at the same 6 game frames): the frame skip is the answer there.
# 067 (2026-12-20): GammaOS's dead work tracker (000) walked every operation of two frames on each CPU read of
# cached memory while it learned: the first 300 frames after a start or a state load and again after every rest
# of 3600. The Luigi's Mansion remake ran at 40 fps instead of 60 for 13 s after each state load and every 75 s
# of play (35 % of the emulation thread in DeadWork::OnCpuRead). The written ranges are kept as two interval
# sets now; the same 170 s have no such phase.
# 068-071 (2026-12-20): GammaOS's automatic frame skip (azahar-nano 0eed216c), ported, with the core option Frame
# Skip (Auto / Off): while a game runs far under full speed because the host GPU is behind, the GPU work of every
# other frame is left out. Luigi's Mansion 2's title screen: 22.0 emulated refreshes a second against 12.5. A
# frame is left out only with the host 8 ms or more behind and the emulation behind real time and under 90 %:
# Castlevania in play loses no picture or a few (59.5 and 58.8 retro_run calls a second against 59.7 and 59.5
# without). 069 keeps the right eye skip's frame windows right beside it. 070: the libretro log backend handed
# each line to RetroArch's log callback as its format string. 071: with the GPU's thread a refresh presented, at
# random, the buffer swapped in at it or the one before, in every game; the swap is applied before the present now.
TAG="2127.1.1"
NANO="8d68e5ecaab"
# Profile for clang's profile-guided optimisation: Super Mario 3D Land played
# on an RG52 Mini with an instrumented build of this recipe (2026-10-20),
# merged with GammaOS's own for azahar-nano (21714041b96, 2026-10-13: Kirby,
# Senran Kagura, Metroid, Pokemon Sun, Mario Kart 7 and Super Mario 3D Land
# save states), ours weighted 2 so both carry about the same total count.
# Theirs alone fits this build badly: made on Android (libc++, the NDK's
# clang 18), 44% of its counts are on functions whose code differs here, and
# clang drops those. Ours names file-local functions by the path of their
# source, so its paths are those of this tree in the image build's chroot,
# /home/ark/rk3562_core_builds/azahar (they carry 6% of the merged counts;
# with the training tree's paths a chroot build lost them). A new profile
# changes this line, so the recipe's cache key changes with it.
# 2026-11-27 (2127.0.1): that profile merged with one trained on 2127 here (an
# instrumented build of this recipe in that path; Super Mario 3D Land,
# Castlevania, Luigi's Mansion and Sonic Generations, 150 s each from boot), the
# new runs weighted 4 so both carry about the same total count; functions 2127
# changed keep their old record under its old hash, which clang does not take.
# Against the old profile alone on the same core, both warm: the same fps, the
# main thread 1-2 points of a core less (3D Land 37 against 38%, Luigi's
# Mansion 36-37 against 38%), the GPU thread up to 4 (Sonic Generations 10-11
# against 14%). The core's crash on exit still leaves its profile written.
# 2026-12-17 (2127.1.1): that profile merged with one trained on 2127.1.1 the same way (the four
# games, 150 s each; Super Mario 3D Land's run done again, as its first one crashed on exit before
# the profile was written), the new runs weighted 8 so both carry about the same total count. Against
# the 2127 profile on the same core: the same fps, the same CPU.
# 2026-12-20 (1.14: the series 000-071, with NCE and the frame skip): that profile merged with one trained on
# this series the same way, in play this time: Super Mario 3D Land, Castlevania, the Luigi's Mansion remake and
# Sonic Generations 90 s each from the owner's save states with the frame skip off (the instrumented core is
# slow, and every other frame left out is not what a game at full speed runs), Luigi's Mansion 2's title and
# Sonic Lost World from their start with it on Auto; the new runs weighted 22 so both carry about the same total
# count. Luigi's Mansion 2's first run left a profile llvm-profdata merged with "invalid profile created" (one
# value-profile site with a repeated value): run again, clean. Against the 2127.1.1 profile on the same core: the
# same fps at the 60 fps limit with RetroArch's threads 2-3 points of a core lower in the four games; in fast
# forward Super Mario 3D Land 118.3 core frames a second against 118.0, the remake 86.2 against 83.0.
PGO="pgo/azahar-nano-21271-20261220.profdata.gz"
PGO_SHA256="72a9d3800bc0b52ddb3cdb188318b5379b084277d9b03b6a8b9abb7e320ec4c8"

	# Libretro Azahar (Nintendo 3DS) build
	if [[ "$var" == "azahar" ]] && [[ "$bitness" == "64" ]]; then
	 cd $cur_wd
	  if [ "$(sha256sum ${PGO} | cut -c1-64)" != "${PGO_SHA256}" ]; then
		echo " "
		echo "The azahar PGO profile ${PGO} is missing or not the one this recipe names.  Stopping here."
		exit 1
	  fi
	  # clang reads the profile (llvm-profdata 19 made it; Debian trixie's clang is 19)
	  if ! dpkg -s clang &>/dev/null; then
		apt-get -y update && apt-get -y install clang
		if [[ $? != "0" ]]; then
		  echo " "
		  echo "Could not install clang.  Stopping here."
		  exit 1
		fi
	  fi
	  rm -rf azahar/
	  git clone --recursive --depth=1 --shallow-submodules -b ${TAG} https://github.com/azahar-emu/azahar.git azahar
	  if [[ $? != "0" ]]; then
		echo " "
		echo "There was an error while cloning the azahar git.  Is Internet active or did the git location change?  Stopping here."
		exit 1
	  fi
	  cp patches/azahar-patch* azahar/.
	  gunzip -c ${PGO} > azahar/azahar.profdata

	  cd azahar
	  for patching in azahar-patch*
	  do
		   patch -Np1 < "$patching"
		   if [[ $? != "0" ]]; then
			echo " "
			echo "There was an error while applying $patching.  Stopping here."
			exit 1
		   fi
		   rm "$patching"
	  done

	  mkdir build
	  cd build
	  # OpenGL is off by default on aarch64 Linux. RetroArch here runs the gl
	  # driver on GLES (KMS), so build it, and have the core ask for a GLES 3
	  # context: USING_GLES, which upstream sets only for Android. Vulkan too,
	  # for the vulkan driver, which is the one RetroArch uses for this core.
	  # clang with the profile. On the RG52 Mini (Super Mario 3D Land, 1-1,
	  # CPU capped at 816 MHz) azahar-nano ran at 24.7 fps without one, 24.8
	  # with GammaOS's alone and at 30 with this one; with the CPU at 1008 MHz
	  # 2126.2 ran at 24 fps, this core at 30. 30 was the GPU's limit then, half
	  # the game's speed; patches 006-008 brought it to the full 60. Upstream's LTO
	  # is off: it added nothing on top of a profile here and would need lld.
	  # CLANG_CC/CLANG_CXX: dArkOS's image build hands in the amd64 build of
	  # this clang, mounted into its arm64 chroot, which runs without qemu
	  # (its xtool.sh); the same compiler, so the same core.
	  pgo_flags="-fprofile-use=$cur_wd/azahar/azahar.profdata -Wno-profile-instr-unprofiled -Wno-profile-instr-out-of-date -Wno-backend-plugin"
	  cmake .. -G Ninja \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_C_COMPILER=${CLANG_CC:-/usr/bin/clang} \
		-DCMAKE_CXX_COMPILER=${CLANG_CXX:-/usr/bin/clang++} \
		-DENABLE_LIBRETRO=ON \
		-DENABLE_OPENGL=ON \
		-DENABLE_VULKAN=ON \
		-DENABLE_TESTS=OFF \
		-DENABLE_LTO=OFF \
		-DCITRA_WARNINGS_AS_ERRORS=OFF \
		-DCMAKE_C_FLAGS="${pgo_flags}" \
		-DCMAKE_CXX_FLAGS="-DUSING_GLES ${pgo_flags}"
	  ninja -j$(nproc) citra_libretro

	  if [[ $? != "0" ]]; then
		echo " "
		echo "There was an error while building the azahar libretro core.  Stopping here."
		exit 1
	  fi

	  strip bin/Release/azahar_libretro.so

	  if [ ! -d "../../cores64/" ]; then
		mkdir -v ../../cores64
	  fi

	  cp bin/Release/azahar_libretro.so ../../cores64/.

	  echo ${TAG}+azahar-nano-${NANO} > ../../cores64/azahar_libretro.so.commit

	  echo " "
	  echo "azahar_libretro.so has been created and has been placed in the rk3566_core_builds/cores64 subfolder"
	fi
