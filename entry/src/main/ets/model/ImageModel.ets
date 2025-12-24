/*
 * Copyright (c) 2022 Huawei Device Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

import { image } from '@kit.ImageKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { dataSharePredicates } from '@kit.ArkData';
import { Context } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { resourceManager } from '@kit.LocalizationKit';
import PictureItem from './PictureItem';
import { CommonConstants as Common } from '../common/CommonConstants';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = '[ImageModel]';

export default class ImageModel {
  private phAccessHelper: photoAccessHelper.PhotoAccessHelper | null = null;
  private context: Context;

  constructor(context: Context) {
    this.phAccessHelper = photoAccessHelper.getPhotoAccessHelper(context);
    this.context = context;
  }

  async getAllImg(): Promise<photoAccessHelper.PhotoAsset[]> {
    hilog.info(0x0000, TAG, 'getAllImg');
    let photoList: Array<photoAccessHelper.PhotoAsset> = [];
    if (this.phAccessHelper === null) {
      hilog.error(0x0000, TAG, 'phAccessHelper fail');
      return photoList;
    }
    let fileKeyType = photoAccessHelper.PhotoKeys.PHOTO_TYPE;
    let predicates: dataSharePredicates.DataSharePredicates = new dataSharePredicates.DataSharePredicates();
    hilog.info(0x0000, TAG, fileKeyType);
    let fetchOptions: photoAccessHelper.FetchOptions = {
      fetchColumns: [],
      predicates: predicates
    };

    try {
      let fetchResult: photoAccessHelper.FetchResult<photoAccessHelper.PhotoAsset> =
        await this.phAccessHelper.getAssets(fetchOptions);
      if (fetchResult !== undefined) {
        hilog.info(0x0000, TAG, 'fetchResult success');
        let photoAsset: Array<photoAccessHelper.PhotoAsset> = await fetchResult.getAllObjects();
        if (photoAsset !== undefined && photoAsset.length > 0) {
          for (let i = 0; i < photoAsset.length; i++) {
            if (photoAsset[i].photoType === 1) {
              photoList.push(photoAsset[i]);
            }
          }
        }
      }
    } catch (err) {
      hilog.error(0x0000, TAG, 'getAssets failed, message = ', err);
    }
    hilog.info(0x0000, TAG, 'photoList success');
    return photoList;
  }


  async splitPicFromResource(resourceId: number): Promise<PictureItem[]> {
    let imagePixelMap: PictureItem[] = [];
    hilog.info(0x0000, TAG, `raw--splitPicFromResource START: resourceId = ${resourceId}`);
    try {
      hilog.info(0x0000, TAG, 'raw--splitPicFromResource Step1: Getting resourceManager');
      let resourceMgr: resourceManager.ResourceManager = this.context.resourceManager;
      if (resourceMgr === undefined) {
        hilog.error(0x0000, TAG, 'raw--splitPicFromResource ERROR: resourceManager is undefined');
        return imagePixelMap;
      }
      hilog.info(0x0000, TAG, 'raw--splitPicFromResource Step2: resourceManager obtained');
      
      hilog.info(0x0000, TAG, `raw--splitPicFromResource Step3: Calling getMediaContent with resourceId = ${resourceId}`);
      // 使用 getMediaContent 获取资源数据
      let imageData: Uint8Array = await resourceMgr.getMediaContent(resourceId);
      hilog.info(0x0000, TAG, `raw--splitPicFromResource Step4: getMediaContent returned, imageData = ${imageData ? 'not null' : 'null'}`);
      
      if (imageData === undefined || imageData.length === 0) {
        hilog.error(0x0000, TAG, `raw--splitPicFromResource ERROR: getMediaContent failed, imageData is undefined or empty. length = ${imageData ? imageData.length : 'undefined'}`);
        return imagePixelMap;
      }
      
      hilog.info(0x0000, TAG, `raw--splitPicFromResource Step5: imageData length = ${imageData.length}`);
      
      hilog.info(0x0000, TAG, 'raw--splitPicFromResource Step6: Converting Uint8Array to ArrayBuffer');
      // 将 Uint8Array 转换为 ArrayBuffer
      let arrayBuffer: ArrayBuffer = imageData.buffer.slice(imageData.byteOffset, imageData.byteOffset + imageData.byteLength);
      hilog.info(0x0000, TAG, `raw--splitPicFromResource Step7: ArrayBuffer created, byteLength = ${arrayBuffer.byteLength}`);
      
      hilog.info(0x0000, TAG, 'raw--splitPicFromResource Step8: Creating ImageSource from ArrayBuffer');
      // 使用 ArrayBuffer 创建 ImageSource
      let imageSource: image.ImageSource = image.createImageSource(arrayBuffer);
      if (imageSource === undefined) {
        hilog.error(0x0000, TAG, 'raw--splitPicFromResource ERROR: createImageSource returned undefined');
        return imagePixelMap;
      }
      hilog.info(0x0000, TAG, 'raw--splitPicFromResource Step9: ImageSource created successfully');
      
      hilog.info(0x0000, TAG, 'raw--splitPicFromResource Step10: Getting imageInfo');
      let imageInfo: image.ImageInfo = await imageSource.getImageInfo();
      if (imageInfo === undefined) {
        hilog.error(0x0000, TAG, 'raw--splitPicFromResource ERROR: getImageInfo returned undefined');
        return imagePixelMap;
      }
      
      hilog.info(0x0000, TAG, `raw--splitPicFromResource Step11: imageInfo obtained, width = ${imageInfo.size.width}, height = ${imageInfo.size.height}`);
      let height: number = imageInfo.size.height / Common.SPLIT_COUNT;
      hilog.info(0x0000, TAG, `raw--splitPicFromResource Step12: Calculated height per piece = ${height}`);
      
      hilog.info(0x0000, TAG, `raw--splitPicFromResource Step13: Starting to create puzzle pieces, SPLIT_COUNT = ${Common.SPLIT_COUNT}`);
      for (let i = 0; i < Common.SPLIT_COUNT; i++) {
        for (let j = 0; j < Common.SPLIT_COUNT; j++) {
          let picItem: PictureItem;
          if (i === Common.SPLIT_COUNT - 1 && j === Common.SPLIT_COUNT - 1) {
            hilog.info(0x0000, TAG, `raw--splitPicFromResource Creating empty piece at position (${i}, ${j})`);
            picItem = new PictureItem(Common.PICTURE_ITEM_NUMBER, {} as image.PixelMap);
            imagePixelMap.push(picItem);
          } else {
            let pieceWidth = imageInfo.size.width / Common.SPLIT_COUNT;
            let pieceHeight = height;
            let x = j * pieceWidth;
            let y = i * height;
            hilog.info(0x0000, TAG, `raw--splitPicFromResource Creating piece at (${i}, ${j}): x=${x}, y=${y}, width=${pieceWidth}, height=${pieceHeight}`);
            let decodingOptions: image.DecodingOptions = {
              desiredRegion: {
                size: {
                  height: pieceHeight,
                  width: pieceWidth
                },
                x: x,
                y: y
              }
            }
            let pixelMap: image.PixelMap = await imageSource.createPixelMap(decodingOptions);
            hilog.info(0x0000, TAG, `raw--splitPicFromResource Created pixelMap for piece (${i}, ${j}), pixelMap = ${pixelMap ? 'not null' : 'null'}`);
            imagePixelMap.push(
              new PictureItem(i * Common.SPLIT_COUNT + j, pixelMap));
          }
        }
      }
      hilog.info(0x0000, TAG, `raw--splitPicFromResource Step14: Finished creating ${imagePixelMap.length} puzzle pieces`);
      // 使用 Uint8Array 数据，无需关闭文件描述符
      // 资源数据会自动被垃圾回收
    } catch (err) {
      hilog.error(0x0000, TAG, `raw--splitPicFromResource ERROR: error code=${(err as BusinessError).code}, message=${(err as BusinessError).message}`);
      hilog.error(0x0000, TAG, `raw--splitPicFromResource ERROR stack: ${JSON.stringify(err)}`);
    }
    hilog.info(0x0000, TAG, `raw--splitPicFromResource END: Returning ${imagePixelMap.length} pieces`);
    return imagePixelMap;
  }
}