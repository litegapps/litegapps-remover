# Copyright 2020 - 2025 The Litegapps Project
# customize.sh 
# latest update 27-03-2025
# By wahyu6070

chmod 755 $MODPATH/bin/functions
#litegapps functions
. $MODPATH/bin/functions

LITEGAPPS=/data/media/0/Android/litegapps
log=$LITEGAPPS/litegapps_remover.log
files=$MODPATH/files
tmp=$MODPATH/tmp
LIST=$MODPATH/list/aosp
[ "$TYPEINSTALL" ] || TYPEINSTALL=magisk


cdir $(diname $log)

#path
if [ -f /system_root/system/build.prop ]; then
		SYSTEM=/system_root/system 
	elif [ -f /system_root/build.prop ]; then
		SYSTEM=/system_root
	elif [ -f /system/system/build.prop ]; then
		SYSTEM=/system/system
	else
		SYSTEM=/system
	fi

	if [ ! -L $SYSTEM/vendor ]; then
		VENDOR=$SYSTEM/vendor
	else
		VENDOR=/vendor
	fi

	# /product dir (android 10+)
	if [ ! -L $SYSTEM/product ]; then
		PRODUCT=$SYSTEM/product
	else
		PRODUCT=/product
	fi

	# /system_ext dir (android 11+)
	if [ ! -L $SYSTEM/system_ext ]; then
		SYSTEM_EXT=$SYSTEM/system_ext
	else
		SYSTEM_EXT=/system_ext
	fi

litegapps_info


[ ! -f $SYSTEM/build.prop ] && report_bug "System build.prop not found"

#developer mode
if [ -f /sdcard/Android/litegapps/mode_developer ]; then
	DEV_MODE=ON
else
	DEV_MODE=OFF
fi

SDKTARGET=$(getp ro.build.version.sdk $SYSTEM/build.prop)
findarch=$(getp ro.product.cpu.abi $SYSTEM/build.prop | cut -d '-' -f -1)
case $findarch in
arm64) ARCH=arm64 ;;
armeabi) ARCH=arm ;;
x86) ARCH=x86 ;;
x86_64) ARCH=x86_64 ;;
*) report_bug " <$findarch> Your Architecture Not Support" ;;
esac

#mode installation
[ $TYPEINSTALL ] || TYPEINSTALL=magisk_module
case $TYPEINSTALL in
kopi)
	sedlog "- Type install KOPI module"
;;
magisk)
	sedlog "- Type install KOPI installer convert to magisk module"
;;
*)
	sedlog "- Type install MAGISK module"
;;
esac


#bin
bin=$MODPATH/bin/$ARCH

chmod -R 755 $bin

#checking format file
if [ -f $files/files.tar.xz ]; then
	format_file=xz
elif [ -f $files/files.tar.br ]; then
	format_file=brotli
else
	report_bug "File Gapps not found or format not support"
	listlog $files
fi
sedlog "Format file : $format_file"


#checking executable
for W in $format_file tar zip; do
	test ! -f $bin/$W && report_bug "Please add executable <$W> in <$bin/$W>"
done

#extracting file format
printlog "- Extracting Gapps"
case $format_file in
xz)
	$bin/xz -d $files/files.tar.xz || report_bug "Failed extract <files.tar.xz>"
;;
brotli)
	$bin/brotli -dj $files/files.tar.br || report_bug "Failed extract <files.tar.br>"
	;;
*)
	report_bug "File format not support"
	listlog $files ;;
esac

#extract tar files
printlog "- Extracting Archive"
if [ -f $files/files.tar ]; then
	cdir $MODPATH/modules
	$bin/tar -xf $files/files.tar -C $MODPATH/modules
else
	report_bug "File <files.tar> not found !!!"
fi


#cheking sdk files
if [ ! -d $MODPATH/modules/$ARCH/$SDKTARGET ]; then
	printlog "! Apps files not support in your android version [SKIP]"
fi


PARTITIONS="
$SYSTEM
$PRODUCT
$SYSTEM_EXT
"


## app and priv-app debloat
if $BOOTMODE; then
	printlog "- Debloating Systemless"
	#app
	if $APATCH || $KSU; then
	for B1 in app priv-app; do
		for B2 in $(READ_FILE $LIST/app); do
			if [ -d $SYSTEM/$B1/$B2 ]; then
				printlog "- Debloating Dir $SYSTEM/$B1/$B2"
				cdir $MODPATH/system/$B1/$B2
				touch $MODPATH/system/$B1/$B2/${B2}.apk
			fi
			if [ -d $PRODUCT/$B1/$B2 ]; then
				printlog "- Debloating Dir $PRODUCT/$B1/$B2"
				cdir $MODPATH/system/product/$B1/$B2
				touch $MODPATH/system/product/$B1/$B2/${B2}.apk
			fi
			if [ -d $SYSTEM_EXT/$B1/$B2 ]; then
				printlog "- Debloating Dir $SYSTEM_EXT/$B1/$B2"
				cdir $MODPATH/system/system_ext/$B1/$B2
				touch $MODPATH/system/system_ext/$B1/$B2/${B2}.apk
			fi
		done
	done
	else
	for B1 in app priv-app; do
		for B2 in $(READ_FILE $LIST/app); do
			if [ -d $SYSTEM/$B1/$B2 ]; then
				printlog "- Debloating Dir $SYSTEM/$B1/$B2"
				cdir $MODPATH/system/$B1/$B2/.replace
			fi
			if [ -d $PRODUCT/$B1/$B2 ]; then
				printlog "- Debloating Dir $PRODUCT/$B1/$B2"
				cdir $MODPATH/system/product/$B1/$B2/.replace
			fi
			if [ -d $SYSTEM_EXT/$B1/$B2 ]; then
				printlog "- Debloating Dir $SYSTEM_EXT/$B1/$B2"
				cdir $MODPATH/system/system_ext/$B1/$B2/.replace
			fi
		done
	done
	
	fi
	
else
	for A1 in $PARTITIONS; do
		for A2 in app priv-app; do
			for A3 in $(READ_FILE $LIST/app); do
				if [ -d $A1/$A2/$A3 ]; then
					printlog "- Removing Dir $A1/$A2/$A3"
					del $A1/$A2/$A3
				fi
			done
		done
	done
fi

#
# etc,framework,lib and overlay debloat
#

if $BOOTMODE; then
	#overlay
	for B1 in overlay; do
		for B2 in $(READ_FILE $LIST/overlay); do
			if [ -d $SYSTEM/$B1 ]; then
				cd $SYSTEM/$B1
				for B3 in $(find * -name $B2); do
					if [ -d $SYSTEM/$B1/$B3 ]; then
						printlog "- Debloating Dir $SYSTEM/$B1/$B3"
						$MODPATH/system/$B1/$B3/.replace
					elif [ -f $SYSTEM/$B1/$B3 ]; then
						printlog "- Debloating File $SYSTEM/$B1/$B3"
						cdir $(dirname $MODPATH/system/$B1/$B3)
						touch $MODPATH/system/$B1/$B3
					fi
				done
			fi
			if [ -d $PRODUCT/$B1 ]; then
				cd $PRODUCT/$B1
				for B3 in $(find * -name $B2); do
				
					if [ -d $PRODUCT/$B1/$B3 ]; then
						printlog "- Debloating Dir $PRODUCT/$B1/$B3"
						$MODPATH/system/product/$B1/$B3/.replace
					elif [ -f $PRODUCT/$B1/$B3 ]; then
						printlog "- Debloating File $PRODUCT/$B1/$B3"
						cdir $(dirname $MODPATH/system/product/$B1/$B3)
						touch $MODPATH/system/product/$B1/$B3
					fi
				
				done
			fi
			if [ -d $SYSTEM_EXT/$B1 ]; then
				cd $SYSTEM_EXT/$B1
				for B3 in $(find * -name $B2); do
					if [ -d $SYSTEM_EXT/$B1/$B3 ]; then
						printlog "- Debloating Dir $SYSTEM_EXT/$B1/$B3"
						$MODPATH/system/system_ext/$B1/$B2/.replace
					elif [ -f $SYSTEM_EXT/$B1/$B3 ]; then
						printlog "- Debloating File $SYSTEM_EXT/$B1/$B3"
						cdir $(dirname $MODPATH/system/system_ext/$B1/$B3)
						touch $MODPATH/system/system_ext/$B1/$B3
					fi
				done
			fi
		done
	done
	#etc
	for B1 in etc; do
		for B2 in $(READ_FILE $LIST/etc); do
			if [ -d $SYSTEM/$B1 ]; then
				cd $SYSTEM/$B1
				for B3 in $(find * -name $B2); do
					if [ -d $SYSTEM/$B1/$B3 ]; then
						printlog "- Debloating Dir $SYSTEM/$B1/$B3"
						$MODPATH/system/$B1/$B3/.replace
					elif [ -f $SYSTEM/$B1/$B3 ]; then
						printlog "- Debloating File $SYSTEM/$B1/$B3"
						cdir $(dirname $MODPATH/system/$B1/$B3)
						touch $MODPATH/system/$B1/$B3
					fi
				done
			fi
			if [ -d $PRODUCT/$B1 ]; then
				cd $PRODUCT/$B1
				for B3 in $(find * -name $B2); do
					if [ -d $PRODUCT/$B1/$B3 ]; then
						printlog "- Debloating Dir $PRODUCT/$B1/$B3"
						$MODPATH/system/product/$B1/$B3/.replace
					elif [ -f $PRODUCT/$B1/$B3 ]; then
						printlog "- Debloating File $PRODUCT/$B1/$B3"
						cdir $(dirname $MODPATH/system/product/$B1/$B3)
						touch $MODPATH/system/product/$B1/$B3
					fi
				
				done
			fi
			if [ -d $SYSTEM_EXT/$B1 ]; then
				cd $SYSTEM_EXT/$B1
				for B3 in $(find * -name $B2); do
					if [ -d $SYSTEM_EXT/$B1/$B3 ]; then
						printlog "- Debloating Dir $SYSTEM_EXT/$B1/$B3"
						$MODPATH/system/system_ext/$B1/$B2/.replace
					elif [ -f $SYSTEM_EXT/$B1/$B3 ]; then
						printlog "- Debloating File $SYSTEM_EXT/$B1/$B3"
						cdir $(dirname $MODPATH/system/system_ext/$B1/$B3)
						touch $MODPATH/system/system_ext/$B1/$B3
					fi
				done
			fi
		done
	done
	
	#framework
	for B1 in framework; do
		for B2 in $(READ_FILE $LIST/framework); do
			if [ -d $SYSTEM/$B1 ]; then
				cd $SYSTEM/$B1
				for B3 in $(find * -name $B2); do
					if [ -d $SYSTEM/$B1/$B3 ]; then
						printlog "- Debloating Dir $SYSTEM/$B1/$B3"
						$MODPATH/system/$B1/$B3/.replace
					elif [ -f $SYSTEM/$B1/$B3 ]; then
						printlog "- Debloating File $SYSTEM/$B1/$B3"
						cdir $(dirname $MODPATH/system/$B1/$B3)
						touch $MODPATH/system/$B1/$B3
					fi
				done
			fi
			if [ -d $PRODUCT/$B1 ]; then
				cd $PRODUCT/$B1
				for B3 in $(find * -name $B2); do
					if [ -d $PRODUCT/$B1/$B3 ]; then
						printlog "- Debloating Dir $PRODUCT/$B1/$B3"
						$MODPATH/system/product/$B1/$B3/.replace
					elif [ -f $PRODUCT/$B1/$B3 ]; then
						printlog "- Debloating File $PRODUCT/$B1/$B3"
						cdir $(dirname $MODPATH/system/product/$B1/$B3)
						touch $MODPATH/system/product/$B1/$B3
					fi
				
				done
			fi
			if [ -d $SYSTEM_EXT/$B1 ]; then
				cd $SYSTEM_EXT/$B1
				for B3 in $(find * -name $B2); do
					if [ -d $SYSTEM_EXT/$B1/$B3 ]; then
						printlog "- Debloating Dir $SYSTEM_EXT/$B1/$B3"
						$MODPATH/system/system_ext/$B1/$B2/.replace
					elif [ -f $SYSTEM_EXT/$B1/$B3 ]; then
						printlog "- Debloating File $SYSTEM_EXT/$B1/$B3"
						cdir $(dirname $MODPATH/system/system_ext/$B1/$B3)
						touch $MODPATH/system/system_ext/$B1/$B3
					fi
				done
			fi
		done
	done

	#lib
	for B1 in lib lib64; do
		for B2 in $(READ_FILE $LIST/lib); do
			if [ -d $SYSTEM/$B1 ]; then
				cd $SYSTEM/$B1
				for B3 in $(find * -name $B2); do
					if [ -d $SYSTEM/$B1/$B3 ]; then
						printlog "- Debloating Dir $SYSTEM/$B1/$B3"
						$MODPATH/system/$B1/$B3/.replace
					elif [ -f $SYSTEM/$B1/$B3 ]; then
						printlog "- Debloating File $SYSTEM/$B1/$B3"
						cdir $(dirname $MODPATH/system/$B1/$B3)
						touch $MODPATH/system/$B1/$B3
					fi
				done
			fi
			if [ -d $PRODUCT/$B1 ]; then
				cd $PRODUCT/$B1
				for B3 in $(find * -name $B2); do
					if [ -d $PRODUCT/$B1/$B3 ]; then
						printlog "- Debloating Dir $PRODUCT/$B1/$B3"
						$MODPATH/system/product/$B1/$B3/.replace
					elif [ -f $PRODUCT/$B1/$B3 ]; then
						printlog "- Debloating File $PRODUCT/$B1/$B3"
						cdir $(dirname $MODPATH/system/product/$B1/$B3)
						touch $MODPATH/system/product/$B1/$B3
					fi
				
				done
			fi
			if [ -d $SYSTEM_EXT/$B1 ]; then
				cd $SYSTEM_EXT/$B1
				for B3 in $(find * -name $B2); do
					if [ -d $SYSTEM_EXT/$B1/$B3 ]; then
						printlog "- Debloating Dir $SYSTEM_EXT/$B1/$B3"
						$MODPATH/system/system_ext/$B1/$B2/.replace
					elif [ -f $SYSTEM_EXT/$B1/$B3 ]; then
						printlog "- Debloating File $SYSTEM_EXT/$B1/$B3"
						cdir $(dirname $MODPATH/system/system_ext/$B1/$B3)
						touch $MODPATH/system/system_ext/$B1/$B3
					fi
				done
			fi
		done
	done
else
	#overlay
	for A1 in $PARTITIONS; do
		for A2 in overlay; do
			for A3 in $(READ_FILE $LIST/overlay); do
				cd $A1/$A2
				for A4 in $(find * -name $A3); do
					if [ -d $A1/$A2/$A4 ]; then
						print "- Removing Dir $A1/$A2/$A4"
						print "- Removing Dir $A1/$A2/$A4"
						del $A1/$A2/$A4
					elif [ -f $A1/$A2/$A4 ]; then
						print "- Removing File $A1/$A2/$A4"
						del $A1/$A2/$A4
					fi
				done
			done
		done
	done

	#etc
	for A1 in $PARTITIONS; do
		for A2 in etc; do
			for A3 in $(READ_FILE $LIST/etc); do
				cd $A1/$A2
				for A4 in $(find * -name $A3); do
					if [ -d $A1/$A2/$A4 ]; then
						print "- Removing Dir $A1/$A2/$A4"
						del $A1/$A2/$A4
					elif [ -f $A1/$A2/$A4 ]; then
						print "- Removing File $A1/$A2/$A4"
						del $A1/$A2/$A4
					fi
				done
			done
		done
	done

	#framework
	for A1 in $PARTITIONS; do
		for A2 in framework; do
			for A3 in $(READ_FILE $LIST/framework); do
				cd $A1/$A2
				for A4 in $(find * -name $A3); do
					if [ -d $A1/$A2/$A4 ]; then
						print "- Removing Dir $A1/$A2/$A4"
						del $A1/$A2/$A4
					elif [ -f $A1/$A2/$A4 ]; then
						print "- Removing File $A1/$A2/$A4"
						del $A1/$A2/$A4
					fi
				done
			done
		done
	done

	#lib
	for A1 in $PARTITIONS; do
		for A2 in lib lib64; do
			for A3 in $(READ_FILE $LIST/lib); do
				cd $A1/$A2
				for A4 in $(find * -name $A3); do
					if [ -d $A1/$A2/$A4 ]; then
						print "- Removing Dir $A1/$A2/$A4"
						del $A1/$A2/$A4
					elif [ -f $A1/$A2/$A4 ]; then
						print "- Removing File $A1/$A2/$A4"
						del $A1/$A2/$A4
					fi
				done
			done
		done
	done
fi

#module
printlog "- Installing Modules"
for TY in $(ls -1 $MODPATH/modules/$ARCH/$API); do
	printlog "- Installing $TY"
	cp -rdf $MODPATH/modules/$ARCH/$API/$TY/files/system/* $MODPATH/system/
done

exit 0

#Permissions
find $MODPATH/system -type d 2>/dev/null | while read setperm_dir; do
	ch_con $setperm_dir
	chmod 755 $setperm_dir
done

printlog "- Set Permissions"
find $MODPATH/system -type f 2>/dev/null | while read setperm_file; do
	ch_con $setperm_file
	chmod 644 $setperm_file
done

if [ -d $MODPATH/system/product/overlay ]; then
	for FG in $(ls -1 $MODPATH/system/product/overlay); do
		chcon -h u:object_r:vendor_overlay_file:s0 $MODPATH/system/product/overlay/$FG
		chmod 644 $MODPATH/system/product/overlay/$FG
	done

fi

if $BOOTMODE; then
	printlog "- Cleaning Cache"
	TMP_LIST="
	$tmp
	$MODPATH/modules
	$MODPATH/bin
	$MODPATH/list
	$MODPATH/files
	"
	for Y4 in $TMP_LIST; do
		del $Y4
	done
fi
print " "
