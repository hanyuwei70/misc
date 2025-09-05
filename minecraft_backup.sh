#!/bin/bash
# Author: HAN Yuwei <hanyuwei70@gmail.com>
ENDPOINT_URL=""
OSSAPI="aws s3api --profile oss --endpoint-url $ENDPOINT_URL"
DATEFMTSTR="+%Y-%m-%d-%H-%M-%S"
BUCKET_NAME=""
RSYNC_URL=""

UPLOAD_S3=0
UPLOAD_RSYNC=1
RSYNC_PASSWORD_FILE=~/.rsync_pwd

cd ~/backup_links
for instance in $(ls)
do
    echo Start backup $instance ...
    cd ~/backup_links/$instance
        retcode=$?
        if [ "$retcode" -ne "0" ]; then
                echo "cd $instance failed"
                continue
        fi
    latest_file=$(find . -iname \*.zip -printf '%T@ %p\n'|sort -n|tail -1|cut -f2 -d " ")
    if [ -z "$latest_file" ]; then
        echo "$instance latest backup zip is not found, skipped"
        continue
    fi
    filename=$(date -r $latest_file $DATEFMTSTR.zip)
    if [[ "$UPLOAD_S3" -ne 0 ]]; then
#       ossutil64 cp $latest_file oss://sdyg-backup/$instance/
        $OSSAPI head-object --bucket $BUCKET_NAME --key "$instance/$filename" > /dev/null 2>&1
        retcode=$?
        if [ "$retcode" -eq "0" ]; then
            echo "$instance/$filename exists, skipped"
            continue
        fi
        echo "uploading $instance latest backup"
        aws s3 --only-show-errors --profile oss --endpoint-url $ENDPOINT_URL cp $latest_file s3://$BUCKET_NAME/$instance/$filename
            retcode=$?
            if [ "$retcode" -eq "0" ]; then
            echo "$instance upload successful"
            else
                    echo "$instance upload failed"
        fi
    fi
    if [[ "$UPLOAD_RSYNC" -ne 0 ]]; then
        rsync --password-file=$RSYNC_PASSWORD_FILE -az --mkpath $latest_file $RSYNC_URL/sdyg/daily/$instance/
    fi
    cd ~/backup_links
done
