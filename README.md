# Đề tài 37: VGA Memory Game (lật thẻ) trên FPGA Arty A7-35T

## Video demo phiên bản V1

[Video demo Memory Game ](https://drive.google.com/drive/folders/1R8AYI2vHzU9K3HLpTWFF1RFHm18QRNbg?usp=drive_link)

Video demo ghi lại phiên bản **V1** trên kit (bố trí thẻ cố định). Phiên bản **V2 Shuffle** bổ sung chức năng xáo trộn thẻ và đã chạy Behavioral Simulation trên Vivado 2022.2 đến bước khởi tạo ván chơi và lật hai thẻ. Cần xác nhận các kiểm thử còn lại và thử nghiệm V2 trên kit.

## Chức năng

- Bàn chơi 4 × 4 gồm 16 thẻ, 8 cặp ID từ 0 đến 7.
- Hai thẻ được giữ mở trong 1 giây. Trùng ID thì giữ mở và tăng điểm; khác ID thì úp lại.
- Viền vàng đánh dấu con trỏ, viền xanh đánh dấu thẻ đã ghép. Thanh tiến độ và LED0–LED3 biểu diễn số cặp đúng.
- Ghép đủ 8 cặp thì xuất hiện dải xanh báo chiến thắng, trò chơi chờ reset.
- **V2:** xáo trộn vị trí thẻ khi bật nguồn hoặc sau khi nhả SW0 về 0. Ván sau có bố trí khác ván ngay trước.
- VGA 640 × 480, RGB 12 bit; pixel enable 25 MHz từ clock 100 MHz.

## Điều khiển

| Nút | Chức năng |
| --- | --- |
| BTN0 | Di chuyển trái, quay vòng trong hàng |
| BTN1 | Di chuyển phải, quay vòng trong hàng |
| BTN2 | Xuống hàng kế tiếp, quay vòng về hàng đầu |
| BTN3 | Lật/chọn thẻ |
| SW0 | Gạt lên 1 để reset, hạ về 0 để xáo trộn và bắt đầu ván mới |

## Cách xáo trộn thẻ (V2)

1. `INITIAL_CARD_MAP` chứa đúng hai thẻ cho mỗi ID 0–7.
2. `lfsr.vhd` tạo chuỗi giả ngẫu nhiên 16 bit chạy liên tục với clock 100 MHz, không reset theo SW0. Seed khác 0 được khởi tạo khi cấu hình FPGA.
3. FSM vào `SHUFFLE`, chạy Fisher–Yates từ chỉ số 15 về 1. Mỗi bước lấy 4 bit thấp LFSR làm chỉ số j; nếu j lớn hơn chỉ số hiện tại thì bỏ mẫu và thử lại ở chu kỳ tiếp theo. Hoán đổi hai vị trí hợp lệ không làm mất/thừa bất kỳ thẻ nào.
4. `SHUFFLE_CHECK` kiểm tra bố trí cuối. Nếu giống hệt ván trước, xoay mảng một vị trí để bảo đảm hai ván liên tiếp khác nhau. Mọi thao tác phím đều bị bỏ qua trong hai trạng thái xáo trộn.
5. `card_layout` truyền cùng một mảng thẻ từ `memory_game` sang `game_renderer`. Logic so sánh và VGA sử dụng cùng ID.
6. Trò chơi trở về `WAIT_FIRST`; tất cả thẻ úp, điểm 0. Không xáo trộn khi đang chơi hoặc khi vừa thắng; giữ màn hình WIN cho tới khi reset.

LFSR là giả ngẫu nhiên, không tạo entropy thực sự; ván đầu sau nạp lại bitstream có thể lặp nếu thời điểm khởi động giống nhau. Bản này không bảo đảm phân bố tuyệt đối đồng đều giữa mọi hoán vị.

## Phần cứng

- Digilent Arty A7-35T: `xc7a35ticsg324-1L`, clock 100 MHz.
- Digilent Pmod VGA cắm JB và JC; cáp và màn hình VGA.
- Không thay đổi file XDC so với V1. Không nối VGA trực tiếp vào chân FPGA.
- Không cần MicroBlaze hoặc Clocking Wizard. Tần số quét khoảng 59,52 Hz (25 MHz / 800 / 525).

## Cấu trúc thư mục

```
src/
  memory_pkg.vhd       Kiểu dữ liệu và bộ thẻ khởi tạo
  lfsr.vhd             Bộ sinh giả ngẫu nhiên V2
  button_debounce.vhd  Đồng bộ và chống dội nút
  memory_game.vhd      FSM, xáo trộn, luật chơi
  vga_controller.vhd   Bộ đếm tọa độ và HSYNC/VSYNC
  game_renderer.vhd    Dựng hình dựa trên card_layout
  top.vhd              Tích hợp module
constraints/
  arty_a7_memory.xdc
sim/
  tb_memory_game.vhd
tests/
  check_shuffle_model.py
docs/
  waveform_memory_game.png      (waveform V1)
  waveform_memory_game_v2.png   (waveform V2)
create_project.tcl
```

## Tạo project Vivado 2022.2

1. Giải nén kho mã nguồn vào thư mục mới (không dùng chung project V1).
2. Vivado → Tools → Run Tcl Script → chọn `create_project.tcl`.
3. Kiểm tra Design Sources: `top`; Simulation Sources: `tb_memory_game`.
4. Run Simulation → Run Behavioral Simulation. Trong Tcl Console của Simulation, chạy `run 150 us` hoặc Run All (TB V2 tự dừng clock khi hoàn thành).
5. Kiểm tra không có assertion failure, có thông báo `PASS: V2 SHUFFLE TEST COMPLETE`.
6. Run Synthesis → Run Implementation → Generate Bitstream → Open Hardware Manager → Program Device.
7. Gạt SW0 lên 1 rồi xuống 0. Lật thử vài thẻ, reset lại và kiểm tra vị trí ID đã thay đổi. Kiểm tra ghép đủ 8 cặp, trạng thái WIN và reset ván mới.

Nếu tạo project thủ công, chọn part `xc7a35ticsg324-1L`, thêm toàn bộ 7 file VHDL trong `src/`, XDC trong `constraints/` và TB trong `sim/`. Nếu dùng project V1 thì phải thêm `lfsr.vhd` và thay các file đã cập nhật cùng lúc.

## Kiểm thử V2

Testbench sử dụng chính `card_layout` để tìm cặp đúng/sai, không giả định các chỉ số thẻ cố định như V1. Tham số `HOLD_CYCLES=8` (80 ns) chỉ dùng cho mô phỏng; trên kit sử dụng 100.000.000 chu kỳ (1 giây).

Các assertion kiểm tra:
- Mỗi ID xuất hiện đúng hai lần.
- Chọn trùng một ô không được tính thành cặp; chọn hai thẻ khác ID thì tự úp.
- Màu thẻ của renderer khớp ID trong mảng xáo trộn.
- Ghép đủ 8 cặp, `matched=FFFF`, `pairs=8`, `won=1`.
- Khởi động lại năm lần sau khi thắng, các bố trí liên tiếp khác nhau; toàn bộ thẻ úp và điểm về 0.

Kiểm tra độc lập thuật toán bằng Python 3 (không phải mô phỏng VHDL):
```bash
python tests/check_shuffle_model.py
```

### Kết quả kiểm tra thuật toán V2

Mô hình Python đã kiểm tra toàn bộ 65.535 trạng thái khởi tạo LFSR khác 0. Mỗi bố trí có đủ tám cặp và không trùng bố trí trước. Số chu kỳ xáo trộn lớn nhất ghi nhận trong mô hình là 120 (kể cả bước kiểm tra).

![Bố trí thẻ của hai ván liên tiếp](figures/shuffle_model_two_games.png)

[Xem kết quả kiểm tra](figures/shuffle_model_results.txt).

### Waveform V2 trên Vivado 2022.2

![Mô phỏng reset, xáo trộn và chọn thẻ V2](figures/waveform_memory_game_v2.png)

- Sau reset khoảng 70 ns, mảng `layout[0:15]` thay đổi trong quá trình xáo trộn.
- Tín hiệu `ready` chuyển từ 0 lên 1 khoảng 465 ns, báo kết thúc xáo trộn.
- Trong quá trình xáo trộn, `opened=0000`, `matched=0000`, `pairs=0`. Xung chọn thẻ trong khoảng này không mở thẻ.
- Sau khi sẵn sàng, `opened` lần lượt chuyển sang `0001` và `0003` khi chọn hai ô đầu. `matched` và `pairs` vẫn bằng 0 tại phần waveform được chụp.

Testbench đã chỉnh cách tìm cặp bằng chỉ số từ 0 đến 15 và biến đếm số thẻ tìm được. Để xác nhận toàn bộ bài kiểm thử, chạy `run 150 us` hoặc Run All và kiểm tra dòng `PASS: V2 SHUFFLE TEST COMPLETE` cùng tín hiệu `done=TRUE`. Ảnh hiện tại ghi nhận đến bước mở hai thẻ đầu; chưa xác nhận kết quả kiểm tra đủ tám cặp và các lần reset sau.

### Waveform V1 đã ghi lại

![Waveform phiên bản V1](figures/waveform_memory_game.png)

Waveform V1 ghi lại hai trường hợp chọn cặp thẻ với mảng cố định.

## Tài liệu tham khảo

- [Digilent Pmod VGA Demo](https://github.com/Digilent/Arty-A7-35-Pmod-VGA)
- [Digilent XDC](https://github.com/Digilent/Arty-A7-35-Pmod-VGA/blob/master/src/constraints/Arty_Master.xdc)
