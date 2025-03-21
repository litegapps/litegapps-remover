# Litegapps Remover Core Script
#
# Copyright 2022-2025 The LiteGapps Project
#

base="`dirname $(readlink -f "$0")`"
#actived bash function colos
del(){ rm -rf "$@"; }
cdir(){ mkdir -p "$@"; }

ch_con(){
chcon -h u:object_r:system_file:s0 "$1" || sedlog "Failed chcon $1"
}
print(){
	echo "$1"
	}
	
printlog(){
	print "$1"
	if [ "$1" != " " ]; then
	echo "$1 [$(date '+%d/%m/%Y %H:%M:%S')]" >> $log
	echo "$1 [$(date '+%d/%m/%Y %H:%M:%S')]" >> $loglive
	else
	print "$1" >> $log
	echo "$1" >> $loglive
	fi
	}
sedlog(){
	echo "[Processing]  $1 [$(date '+%d/%m/%Y %H:%M:%S')]" >> $log
	echo "[Processing]  $1 [$(date '+%d/%m/%Y %H:%M:%S')]" >> $loglive
	}
	
	
#
while_log(){
	echo "$1" | tee -a $log
	}
listlog(){
	echo " " >> $log
	echo "---------- Folder List : $1 ----------" >> $log
	echo " " >> $loglive
	echo "---------- Folder List : $1 ----------" >> $loglive
	find "$1" -type f | while read lol; do
	while_log "| $(du -sah $lol | cut -f 1) | $lol"
	done >> $loglive
	echo "--------------------------------------" >> $log
	echo " " >> $log
	echo "--------------------------------------" >> $loglive
	echo " " >> $loglive
	}

getp(){ grep "^$1" "$2" | head -n1 | cut -d = -f 2; }

printmid() {
  local CHAR=$(printf "$@" | sed 's|\\e[[0-9;]*m||g' | wc -m)
  local hfCOLUMN=$((COLUMNS/2))
  local hfCHAR=$((CHAR/2))
  local indent=$((hfCOLUMN-hfCHAR))
  echo "$(printf '%*s' "${indent}" '') $@"
}

del(){ rm -rf "$@"; }
cdir(){ mkdir -p "$@"; }

ch_con(){
chcon -h u:object_r:system_file:s0 "$1" || sedlog "Failed chcon $1"
}

	
abort(){
	print " " | tee -a $log | tee -a $loglive
	print " !!! $1" | tee -a $log | tee -a $loglive
	print " " | tee -a $log | tee -a $loglive
	[ -d $tmp ] && del $tmp
	exit 1
	}
get_config() {
	getp "$1" "$base/config"
}


ERROR(){
	printlog "[ERROR] <$1>"
	[ -d $tmp ] && del $tmp
	exit 1
	}
BIN_TEST(){
	local INPUT=$1
	if [ "$(command -v $INPUT)" ]; then
		print "$(command -v $INPUT)"
	elif [ -f $bin/$INPUT ]; then
		print "$bin/$INPUT"
	else
		abort "Executable binary nor found <$INPUT>"
	fi
	}
lgapps_unzip(){
	printlog "- Unzip"
	local UNZIP=`BIN_TEST unzip`
	printlog "- Using executable <$UNZIP>"
	find $tmp -name *app -type d | while read DIRAPP; do
	for WAHYU1 in $(ls -1 $DIRAPP); do
		if [ -d $DIRAPP/$WAHYU1 ]; then
			if [ -f $DIRAPP/${WAHYU1}/${WAHYU1}.apk ]; then
				sedlog "Unzipping <<$DIRAPP/${WAHYU1}/${WAHYU1}.apk>>"
				sedlog "To <<$DIRAPP/${WAHYU1}/${WAHYU1}>>"
				test ! -d $DIRAPP/${WAHYU1}/${WAHYU1} && cdir $DIRAPP/${WAHYU1}/${WAHYU1}
				$UNZIP -o $DIRAPP/${WAHYU1}/${WAHYU1}.apk -d $DIRAPP/${WAHYU1}/${WAHYU1} >/dev/null
				if [ -f $DIRAPP/${WAHYU1}/${WAHYU1}.apk ]; then
					sedlog "- Deleting $DIRAPP/${WAHYU1}/${WAHYU1}.apk"
					del $DIRAPP/${WAHYU1}/${WAHYU1}.apk
				fi
				
			fi
		fi
	done
	done
	}
#
case $(uname -m) in
aarch32 | armv7l) ARCH=arm
;;
aarch64 | armv8l) ARCH=arm64
;;
i386 | i486 |i586 | i686) ARCH=x86
;;
*x86_64*) ARCH=x86_64
;;
*) ERROR "Architecure not support <$(uname -m)>"
;;
esac

export tmp=$base/tmp
export bin=$base/bin/$ARCH
export log=$base/log/make.log
export loglive=$base/log/make_live.log
export out=$base/output


PROP_VERSION=`get_config version`
PROP_VERSIONCODE=`get_config version.code`
PROP_BUILDER=`get_config name.builder`
PROP_SET_TIME=`get_config set.time.stamp`
PROP_SET_DATE=`get_config date.time`
PROP_COMPRESSION=`get_config compression`
PROP_COMPRESSION_LEVEL=`get_config compression.level`
PROP_ARCH=`get_config arch | sed "s/,/ /g"`
PROP_SDK=`get_config api | sed "s/,/ /g"`


#process tmp
for P_TMP in $base/log $tmp; do
	[ -d $P_TMP ] && del $P_TMP && cdir $P_TMP || cdir $P_TMP
done



make_tar(){
	print "- Make tar apk"
	local TAR=`BIN_TEST tar`
	printlog "- Using executable <$TAR>"
	find $tmp -type d | while read folname; do
	local DIR_INPUT=`basename $folname`
	local G7
	for G7 in system product system_ext vendor; do
		if [ $DIR_INPUT = $G7 ]; then
			for i1 in $(ls -1 $folname); do
				if [ -d $folname/$i1 ]; then
					for i2 in $(ls -1 $folname/$i1); do
						cd $folname/$i1
						sedlog "- Creating .tar $folname/$i1/$i2"
						$TAR -cf $i2.tar $i2
						del $i2
						cd /
        			done
        		fi
        	done
    	fi
	done
	done
}
make_tar_arch(){
	printlog "- Make files.tar"
	cd $tmp
	local TAR=`BIN_TEST tar`
	printlog "- Using executable <$TAR>"
	$TAR -cf "files.tar" *
	cd /
	for RM_LIST_TMP in $(ls -1 $tmp); do
		if [ -d $tmp/$RM_LIST_TMP ]; then
    		sedlog "- Removing $tmp/$RM_LIST_TMP"
    		del $tmp/$RM_LIST_TMP
    	fi
	done
}
make_archive(){
	compression=$(get_config compression)
	lvlcom=$(get_config compression.level)
	printlog "- Building archive : $compression"
	printlog "- Level Compression : $lvlcom"
	cd $tmp
	for archi in $(ls -1 $tmp); do
		case $compression in
		xz)
		if [ "$lvlcom" -lt 10 ]; then
       	local XZ=`BIN_TEST xz`
       	printlog "- Using executable <$XZ>"
       	$XZ -${lvlcom}e $tmp/$archi
       	del $archi
        else
        	abort "xz level 1-9"
        fi
        ;;
      br | brotli)
        if [ $lvlcom -lt 10 ]; then
        	local BROTLI=`BIN_TEST brotli`
        	printlog "- Using executable <$BROTLI>"
        	$BROTLI -${lvlcom}j $archi
        	del $archi
       else
       	 abort "brotli level 1-9"
       fi
       ;;
     *)
       ERROR "Format $compression Not support"
       ;;
     esac
done

}
set_time_stamp(){
	local input=$1
	if [ $PROP_SET_TIME = true ] && [ $PROP_SET_DATE -eq $PROP_SET_DATE ]; then
		setime -r $input $PROP_SET_DATE
	fi
}
make_zip(){
	local INPUT="$1"
	local OUTPUT="$2"
	local ZIP_LEVEL=`get_config zip.level`
	case $ZIP_LEVEL in
	0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9) ZIP_LEVEL=$ZIP_LEVEL ;;
	*) ZIP_LEVEL=1 ;;
	esac
	#checking binary
	if [ $(command -v zip) ]; then
		local ZIP=`command -v zip`
	elif [ -f $bin/zip ]; then
		local ZIP=$bin/zip
	else
		ERROR "Zip executable not found"
	fi
	cd $INPUT
	test ! -d $(dirname $OUTPUT) && cdir $(dirname $OUTPUT)
	test -f $OUTPUT && del $OUTPUT
	#
	printlog "- Build Zip"
	$ZIP -r${ZIP_LEVEL} $OUTPUT . >/dev/null
	
	if [ $(get_config zip.signer) = "true" ]; then
		#cheking java
		if [ "$(command -v java)" ];then
			printlog "- Zip signer"
			printlog "- Using java <$(command -v java)>"
			java -jar $base/bin/zipsigner.jar $OUTPUT ${OUTPUT}_signed
			if [ $? -eq 0 ]; then
				del $OUTPUT
				mv ${OUTPUT}_signed $OUTPUT
			else
				ERROR "Zip signer <$OUTPUT>"
			fi
		else
			ERROR "Java not installed"
		fi
	
	fi
	printlog " "
	printlog " Exec   : $ZIP"
	printlog " Name   : $(basename $OUTPUT)"
	printlog " Level  : $ZIP_LEVEL"
	printlog " Size   : $(du -sh $OUTPUT | cut -f1)"
	printlog " Output : $OUTPUT"
	printlog "- Done "
	printlog " "
	}
copy_binary_flashable(){
	local INPUT_ARCH=$1
	local CP_OUT=$2
	case $(get_config compression) in
     xz)
       local flashable_bin=xz
     ;;
      br | brotli)
       local flashable_bin=brotli
     ;;
     
     *) local flashable_bin=brotli
     ;;
     esac
	local input_arch=$1
	for W94 in tar zip $flashable_bin; do
		if [ -f $base/bin/$INPUT_ARCH/$W94 ]; then
			cdir $CP_OUT
			cp -pf $base/bin/$INPUT_ARCH/$W94 $CP_OUT/
		else
			ERROR "Binary <$base/bin/$INPUT_ARCH/$W94> not found"
		fi
	done
}
get_android_version(){
	local input=$1
	case $input in
		21) echo 5.0 ;;
		22) echo 5.1 ;;
		23) echo 6.0 ;;
		24) echo 7.0 ;;
		25) echo 7.1 ;;
		26) echo 8.0 ;;
		27) echo 8.1 ;;
		28) echo 9.0 ;;
		29) echo 10.0 ;;
		30) echo 11.0 ;;
		31) echo 12.0 ;;
		32) echo 12.1 ;;
		33) echo 13.0 ;;
		34) echo 14.0 ;;
		35) echo 15.0 ;;
		36) echo 16.0 ;;
	 esac
	}
	
SED(){
	local INPUT=$1
	local OUTPUT=$2
	local FILE=$3
	sed -i 's/'"${INPUT}"'/'"${OUTPUT}"'/g' $FILE
	}
	
MAKE(){
	for W_ARCH in $PROP_ARCH; do
	echo z
	#binary copy architecture type
	BIN_ARCH=$W_ARCH
	 for W_SDK in $PROP_SDK; do
		clear
		echo p
		printmid "Building LiteGapps Remover"
		printlog " "
		printlog "Version : $PROP_VERSION (${PROP_VERSIONCODE})"
		printlog "Builder : $PROP_BUILDER"
		printlog "Compressions : $PROP_COMPRESSION"
		printlog "Compressions Level : $PROP_COMPRESSION_LEVEL"
		printlog "Architecture : $W_ARCH"
		printlog "SDK : $W_SDK"
		printlog "Android Target : $(get_android_version $W_SDK)"
		printlog " "
		[ -d $tmp ] && del $tmp && cdir $tmp || cdir $tmp
		#copying gapps
		if [ -d $base/files/modules/$W_ARCH/$W_SDK ]; then
			test ! -d $tmp/$W_ARCH/$W_SDK && cdir $tmp/$W_ARCH/$W_SDK
			cp -af $base/files/modules/$W_ARCH/$W_SDK/* $tmp/$W_ARCH/$W_SDK/
		else
			printlog "[ERROR] <$base/files/modules/$W_ARCH/$W_SDK> not found"
			sleep 3s
			continue
		fi
		
		make_tar_arch
		make_archive
		WFL=tmp2992
		printlog "- Build flashable"
		cdir $tmp/$WFL
		copy_binary_flashable $BIN_ARCH $tmp/$WFL/bin/$BIN_ARCH
			# copy core/utils/magisk or kopi installer
			for W in functions; do
				if [ -f $base/utils/$W ]; then
					cp -pf $base/utils/$W $tmp/$WFL/bin/
				else
					ERROR "utils <$base/utils/$W> not found"
				fi
			done
			
			# Customize.sh
			if [ -f $base/utils/customize.sh ]; then
				cp -pf $base/utils/customize.sh $tmp/$WFL/
			else
				ERROR "Customize.sh <$base/utils/customize.sh> not found"
			fi
			# LICENSE
			if [ -f $base/utils/LICENSE ]; then
				cp -pf $base/utils/LICENSE $tmp/$WFL/
			else
				ERROR "LICENSE <$base/core/utils/LICENSE> not found"
			fi
			# copy utils files
			for W in README.md; do
				if [ -f $base/utils/$W ]; then
				cp $base/utils/$W $tmp/$WFL/
				else
				ERROR "magisk files <$base/utils/$W> not found"
				fi
			done
		
			cp -af $base/utils/kopi/* $tmp/$WFL/
				
		# copy file.tar.(type archive) in tmp
		for WD in $(ls -1 $tmp); do
			if [ -f $tmp/$WD  ]; then
				test ! -d $tmp/$WFL/files && cdir $tmp/$WFL/files
				cp -pf $tmp/$WD $tmp/$WFL/files/
			fi
		done
		
		#cp list
		test ! -d $tmp/$WFL/list && mkdir -p $tmp/$WFL/list
		cp -af $base/list/* $tmp/$WFL/list/
			
		local MODULE_PROP=$tmp/$WFL/module.prop
		local MODULE_DESC=`get_config desc`
		local MODULE_UPDATE=https://raw.githubusercontent.com/litegapps/updater/main/core/litegapps_remover/${W_ARCH}/${W_SDK}/$WFL/update.json
		
		SED "$(getp name $MODULE_PROP)" "LiteGapps Remover $W_ARCH $(get_android_version $W_SDK) $PROP_STATUS" $MODULE_PROP
		SED "$(getp id $MODULE_PROP)" "litegapps_remover" $MODULE_PROP
		SED "$(getp author $MODULE_PROP)" "$PROP_BUILDER" $MODULE_PROP
		SED "$(getp version $MODULE_PROP)" "v${PROP_VERSION}" $MODULE_PROP
		SED "$(getp versionCode $MODULE_PROP)" "$PROP_VERSIONCODE" $MODULE_PROP
		SED "$(getp date $MODULE_PROP)" "$(date +%d-%m-%Y)" $MODULE_PROP
		SED "$(getp description $MODULE_PROP)" "$MODULE_DESC" $MODULE_PROP
		sed -i 's,'"$(getp updateJson $MODULE_PROP)"','"${MODULE_UPDATE}"',g' $MODULE_PROP
			
		local NAME_ZIP="LiteGapps_Remover_${W_ARCH}_$(get_android_version $W_SDK)_v${PROP_VERSION}.zip"
		local OUT_ZIP=$out/litegapps_remover/$W_ARCH/$W_SDK/$NAME_ZIP
		make_zip $tmp/$WFL $OUT_ZIP
		done
	 done
	}
rm -rf $tmp

case "$1" in
make)
MAKE
;;
restore)
echo
;;
clean)
echo
;;
*)
print " usage : bash make.sh <menu>"
print " "
print " menu :"
print " make            make litegapps remover"
print " restore         restoring files"
print " clean           clean file and directtory"
print " "
;;
esac


