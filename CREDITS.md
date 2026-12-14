# 万象纪元 · 内容与依赖

本次试玩使用的菜单画作《曦港晨光》由 OpenAI 图像生成工具根据原创描述生成，存放在 assets/art/dawn.png。未提取其他游戏的任何资源。地形、海岸、纸图、植被、篷车、人物、船体、曲面帆、田畦、桥梁和建筑使用本项目编写的 GDScript 与着色器实时生成。罗盘为原创 SVG，其他图标由 tools/icons.py 输出。两首约 32 秒的循环主题及七种短提示由 tools/score.py 合成，另有四条 9 秒循环环境声，由 tools/soundscape.py 使用带限噪声、谐波和滑音合成海浪、溪流、树丛鸟鸣和市集。没有外部采样。中文和西文字体由操作系统提供，没有随包分发字体文件。

运行时采用 [Godot Engine 4.5.1 标准版](https://github.com/godotengine/godot-builds/releases/tag/4.5.1-stable)，按 MIT 许可使用。随附 GODOT-LICENSES.txt 为该运行时提供的版权声明及第三方组件通知。正式发行前仍需完成资产来源、命名、平台分发和签名审核。

| 官方文件 | 已比对的 SHA-256 |
|---|---|
| Godot_v4.5.1-stable_macos.universal.zip | 65c27959d02aaacfc131ec7ecb90179ba8045200cb02982bf2be96d117010b8a |
| Godot_v4.5.1-stable_win64.exe.zip | defccc78669e644861b4247626b01ae362cd9f23975edf19c8bfd2eb1f6a1783 |

试玩包通过标准版引擎加载编译后的 PCK。没有修改引擎可执行文件。纯源码构建不需要生成图标和音乐，重建音频时需 Python 与 NumPy。未附带第三方游戏资产或字体。
