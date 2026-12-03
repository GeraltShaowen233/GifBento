# GifBento 永久版商店配置

应用内使用的商品 ID：`gifbento_pro_lifetime`

## App Store Connect

1. 创建“非消耗型”App 内购买项目，商品 ID 填写 `gifbento_pro_lifetime`。
2. 选择美国作为基准地区，设置最接近 **US$6.99** 的价格点。
3. 保留 Apple 自动生成的其他地区价格；仅在确有需要时单独覆盖某个地区。
4. 在 App 的“价格与销售范围”中取消中国大陆，而不是删除永久版商品。
5. 补齐审核截图和说明，并使用 StoreKit 测试或沙盒账号验证购买与恢复购买。

## Google Play Console

1. 创建“一次性商品”，商品 ID 填写 `gifbento_pro_lifetime`。
2. 创建非消耗型购买选项，以 **US$6.99** 为基准价格。
3. 选择准备上线的国家和地区，让 Google Play 自动换算当地价格。
4. 保存并激活商品后，通过封闭测试轨道和许可测试账号验证购买、取消及恢复。

### Play Billing Lab

Debug 构建已经仅在 `android/app/src/debug/AndroidManifest.xml` 中开启 Billing Overrides，Release 构建不会带入这些测试标记。使用 Play Billing Lab 时：

1. 用许可测试账号登录 Play Billing Lab，并先打开 Billing Lab，再打开 GifBento。
2. 用“始终批准”“始终拒绝”“延迟批准”“延迟拒绝”分别测试购买结果。
3. 成功购买后确认首页立即显示永久版；重启及清除应用数据后通过“恢复购买”仍能找回权益。
4. 在 Play Console 对测试订单执行退款并撤销，重新回到 App 后确认永久版被取消。
5. 在 Play Console 的订单记录中确认订单已完成确认；许可测试订单若未确认，会很快自动退款。

## 上架前必须确认

- Android 的 `applicationId` 和 iOS 的 Bundle ID 已从 `com.example.gifbento` 改成最终且不可随意更换的正式 ID。
- 两个平台的商品都已激活，且商品 ID 与代码完全一致。
- 免费用户在两个功能中合计每周只能成功保存 5 个文件；取消保存和保存失败不扣次数。
- 购买、恢复购买、换机或重装后的恢复流程均已用商店测试账号验证。
- App 内展示商店返回的当地价格，而不是把美元价格硬编码为最终成交价。

## 关于纯本地验证

当前方案使用 App Store / Google Play 的官方购买流程，并在本地缓存已确认的永久权益，以便离线使用。恢复购买仍以商店账号记录为准。没有服务器时，无法做到服务器收据校验、跨平台共享权益或强力防篡改；这是纯本地应用的明确取舍。
