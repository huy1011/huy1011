# graphify — plugin Claude Code

Đóng gói [Graphify](https://github.com/Graphify-Labs/graphify) (Apache-2.0) thành plugin: mỗi project
có một **knowledge graph** của code, và Claude **hỏi bản đồ** (qua MCP) thay vì đọc đi đọc lại cả kho file.

## Plugin làm gì

| Thành phần | Tác dụng |
|---|---|
| **MCP server `graphify`** | 12 tool: `query_graph`, `get_node`, `get_neighbors`, `shortest_path`, `affected`, `god_nodes`, `get_community`, `graph_stats`, `get_section`, PR tools. Tự nạp lại khi graph thay đổi. |
| **Hook `SessionStart`** | Chưa có graph → build ngầm. Có rồi → cập nhật ngầm (incremental). Nhắc Claude dùng graph trước khi đọc file. |
| **Hook `Stop`** | Sau mỗi lượt, nếu code đổi so với graph → cập nhật ngầm (tối đa 1 lần / 2 phút). |
| **Skill `graphify`** | Hướng dẫn Claude quy trình: hỏi graph → đọc đúng vài dòng cần thiết. |
| **Lệnh** | `/graphify:build [--force]`, `/graphify:status`, `/graphify:ask <câu hỏi>` |

An toàn chi phí: plugin chỉ build **phần code** bằng tree-sitter (chạy local, `GRAPHIFY_BACKEND=none`) —
**không gọi LLM, không tốn token**, không gửi code ra ngoài. `graphify-out/` được thêm vào
`.git/info/exclude` (không sửa `.gitignore` của bạn).

## Cài đặt

**1. Cài Graphify CLI** (khuyến nghị; nếu bỏ qua, plugin tự dùng `uvx` để tải lần đầu):

```bash
uv tool install "graphifyy[mcp]"     # hoặc: pipx install "graphifyy[mcp]"
```

**2. Cài plugin trong Claude Code:**

```
/plugin marketplace add huy1011/huy1011
/plugin install graphify@huy1011
```

**3. Kết nối sẵn cho một project** (mọi người / mọi session cloud mở repo đó đều có plugin) —
thêm vào `.claude/settings.json` của project:

```json
{
  "extraKnownMarketplaces": {
    "huy1011": { "source": { "source": "github", "repo": "huy1011/huy1011" } }
  },
  "enabledPlugins": { "graphify@huy1011": true }
}
```

Với session Claude Code trên cloud: PyPI được phép mặc định nên `uvx` tự tải Graphify; muốn khởi
động nhanh hơn thì thêm `uv tool install "graphifyy[mcp]"` vào setup script của environment.

## Biến môi trường (tuỳ chọn)

| Biến | Mặc định | Ý nghĩa |
|---|---|---|
| `GRAPHIFY_PLUGIN_DISABLE` | `0` | `1` = tắt hook tự build |
| `GRAPHIFY_REFRESH_THROTTLE` | `120` | Số giây tối thiểu giữa hai lần cập nhật ở hook `Stop` |
| `GRAPHIFY_SPEC` | `graphifyy[mcp]>=0.9.122` | Gói dùng cho `uvx` khi chưa cài CLI |
| `GRAPHIFY_BIN_DIR` | — | Thư mục chứa `graphify` / `graphify-mcp` nếu không nằm trong `PATH` |
| `GRAPHIFY_BACKEND` | `none` | Đặt backend LLM nếu *chủ động* muốn trích xuất docs/PDF/ảnh (tốn token) |

## Kết quả thử nghiệm (28/11/2026, Graphify 0.9.122)

| Repo | File | Graph | Thời gian build |
|---|---|---|---|
| Graphify (`graphify/`) | 246 | 5.817 node, 11.015 edge | ~22 s |
| pallets/click | — | 3.504 node, 6.782 edge | ~15 s |

Một câu hỏi “MCP server nạp và phục vụ graph thế nào?”: `graphify query` trả về ~6,7 KB, chỉ ra
đúng hàm và dòng (`serve.py L46, L103, L3245, L4024…`), so với ~700 KB nếu agent đọc 3 file liên quan
(~100 lần ít hơn trong phép thử này). Con số 71,5x là benchmark của tác giả; mức tiết kiệm thực tế
tuỳ câu hỏi và repo.

## Giới hạn

- Graph code-only: tài liệu/PDF/ảnh chỉ vào graph nếu bạn tự chạy `graphify extract` với backend LLM.
- Cạnh `INFERRED` (vd. đích của lời gọi hàm) là suy luận — cần xác nhận trong code khi quan trọng.
- Sau refactor xoá nhiều code, `graphify update` từ chối ghi graph nhỏ hơn: chạy `/graphify:build --force`.
- Lần đầu dùng `uvx` (chưa cài CLI) có thể chậm vài chục giây khi tải gói.
