# VGA Memory Game trên FPGA Arty A7-35T

Đề tài 37 – Thực tập cơ sở 2

Trò chơi lật thẻ 4 × 4 được thiết kế bằng VHDL trên FPGA Arty A7-35T, hiển thị qua Pmod VGA. Người chơi tìm đủ 8 cặp thẻ giống nhau để chiến thắng.

## Video demo

[Xem video trên kit FPGA (V1)](https://drive.google.com/drive/folders/1R8AYI2vHzU9K3HLpTWFF1RFHm18QRNbg?usp=drive_link)

## Chức năng

- Bàn chơi gồm 16 thẻ, 8 cặp.
- Ghép đúng thì giữ mở thẻ, ghép sai thì tự úp sau 1 giây.
- Hiển thị số cặp đã ghép và trạng thái chiến thắng.
- Phiên bản V2 xáo trộn thẻ khi bắt đầu ván mới bằng LFSR và Fisher–Yates.

## Điều khiển

| Nút | Chức năng |
| --- | --- |
| BTN0 | Sang trái |
| BTN1 | Sang phải |
| BTN2 | Xuống hàng tiếp theo |
| BTN3 | Lật thẻ |
| SW0 | Reset và bắt đầu ván mới khi hạ về 0 |

## Phần cứng và công cụ

- FPGA Arty A7-35T, clock 100 MHz.
- Pmod VGA kết nối JB và JC, màn hình 640 × 480.
- Vivado 2022.2.

## Chạy project

1. Giải nén mã nguồn, mở Vivado và chạy `create_project.tcl` tại Tools → Run Tcl Script.
2. Đặt `top` làm Design Top, `tb_memory_game` làm Simulation Top.
3. Run Behavioral Simulation, sau đó nhập `run 150 us` trong Tcl Console.
4. Run Synthesis → Run Implementation → Generate Bitstream → Program Device.

Thư mục `src/` chứa mã VHDL, `sim/` chứa Testbench và `constraints/` chứa file XDC.
