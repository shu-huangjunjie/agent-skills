---
name: imagegen-picker
description: 用户要求生成或编辑位图（包括点名 imagegen），或测试生图选择流程时使用。用一张中文表单按内置或官方 API 展示参数，先选画幅比例再定像素，支持整套预设、沿用上次和一次提交。纯咨询、识图、普通格式转换不触发。
---

# 生图选单

新的位图生成或改图请求使用本选单。同批只选一次。本次已指定的值优先，包括入口、模型、尺寸、画幅、格式和张数。完整规格、明确的“沿用上次”或“其余按推荐”可直接执行。上次的付费设置只可作为可选预设。

## 聊天内的纵向表单

1. 有待选项时，读取当前可用的 `visualize:visualize` 技能。使用 [show_options.py](scripts/show_options.py) 和其自带模板生成聊天内的单页表单。把文件写到本聊天提供的可视化目录，使用不同的英文文件名区分请求。按 visualize 的内容引用格式在本轮最终回复展示。只展示这一个选择入口。
2. 生图方式排在第一行，随后是当前入口的整套预设。画质和构图复杂度都用“中文档位 · 参数值”，按低到高排列，例如“低 · low”“高 · high”，画质的“自动 · auto”排在末尾。内置由系统选模，两项均标注“提示词要求”，尺寸称“成品尺寸”。官方 API 按所选型号显示实际支持的渲染画质、原生尺寸和复杂度档位。已明确选择的入口在套用预设时保留。
3. 先选画幅比例，再列出该比例可用的像素。支持常见横版、方形、竖版和自定义比例，像素从小到大排列。可直接用预填像素。内置也可选“随原图 · 只定比例”，将比例写进提示词，需要时裁齐成品并报告实际像素。官方 API 按所选比例匹配有效的原生像素，例如 16:9 的 2048 × 1152、3840 × 2160。接口接收 `size`，`aspect` 用于构图和校验。核对返回原图宽高。
4. 用 `--fixed 字段=值` 传入本次已定项。指定画幅用 `--aspect 16:9`、`landscape`、`portrait` 或 `square`。已指定像素时直接推算比例。仅有完整的上次实际出图设置时才传 `--last 字段=值`；旧设置可从宽高恢复比例。预演不覆盖历史出图设置。
5. `--subject` 填本次主题简称，未知时留空让用户在同一张表填写。确实还缺参考图时传 `--need-reference`。保留原对话中的提示、参考图、底色、压缩值和路径。`--intent generate` 表示实际出图，`preview` 表示免费预演，仅说“测试一下”且意图不清楚时用 `choose`。
6. 点提交后执行一次。打不开交互表单时，在一条消息中按入口列出整套预设，接受“内置，精细，9:16，透明 PNG，2 张”等一行回复。手填陌生模型时先核对官方文档和执行器；若参数与已支持型号一致，可用 `--fixed model=实际型号 --model-like 已知型号` 带回同一组选项。始终按用户指定的实际型号执行。

脚本可用本机 Python 直接执行，只读模板、写表单，无网络或密钥依赖。例如用户已选官方 API、16:9 和 1 张时：

```text
python scripts/show_options.py --out <本聊天可视化目录>/image-options.html --subject 上海城市照片 --intent generate --fixed channel=api --aspect 16:9 --fixed n=1
```

提交字段为 `channel`、`model`、`aspect`（宽:高或 auto）、`size`（宽x高或 auto）、`quality`、`background`、`format` 和正整数 `n`。内置与支持该档位的 API 型号另有 `complexity`。内置的 `quality` 和 `complexity` 只用于组织提示词。张数超过单次上限时分批执行。两个已定项冲突时保留其余选择，一次说明问题。

## 执行与试用

- **内置生图**按系统 `imagegen` 技能执行。将画质、构图要求、比例和底色写进提示词，透明度使用工具的 `transparent_background`。选自动时按用途或原图确定。按需等比适配交付像素、导出格式，说明实际原生和交付尺寸。
- **官方 API** 用 [images_api.py](scripts/images_api.py) 和装有 OpenAI Python SDK 与 Pillow 的解释器。Windows 上优先用已有的 `%LOCALAPPDATA%\Codex\imagegen-api-env\Scripts\python.exe`。表单和执行器共用[型号能力表](assets/models.json)。传入 `--model`、`--quality`、`--size`、`--background`、`--n` 和 `--out`。有对应档位才传 `--complexity`，核实过的额外型号可随提交传回 `--model-like`。保留上一代 2.5 的最高画质设置，2.6 显示独立的复杂度档位。[官方图像生成参数](https://developers.openai.com/api/docs/guides/image-generation)
- 输出后缀确定 `output_format`。`--prompt-file` 接受 UTF-8 提示词，参考图或编辑目标可重复传 `--image`，局部编辑可传 `--mask`。每张返回图都核对原始像素、格式和透明度。使用 `https://api.openai.com/v1` 和本机的 `OPENAI_API_KEY`，缺少密钥时保留设置并给出[官方密钥页](https://platform.openai.com/api-keys)。超出本表范围的编辑选项按对应型号和系统 `imagegen` 工作流执行。
- **免费预演**时显示已经提交的设置。官方 API 路径加 `--dry-run` 可在本机核验实际请求字段。
