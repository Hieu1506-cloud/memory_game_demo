# STT 37: VGA Game - Memory (Lat the) | Arty A7-35T

## Video demo

[▶ Video demo kết quả]: (https://drive.google.com/drive/folders/1R8AYI2vHzU9K3HLpTWFF1RFHm18QRNbg?usp=drive_link)

## 1. Pham vi phien ban V1
- 16 the (4 x 4), 8 cap, gia tri the duoc co dinh trong `memory_pkg.vhd`.
- Hai the khac nhau hien 1 giay roi tu up lai.
- Hai the trung nhau duoc giu mo va cong 1 cap.
- Danh dau o dang chon bang vien vang; the dung bang vien xanh.
- Thanh tien do 8 o phia tren va LED0..3 hien thi so cap theo nhi phan.
- Khi tim du 8 cap: dai mau xanh o phia tren (WIN).
- SW0=1 reset, SW0=0 tiep tuc choi.
- Man hinh 640x480, pixel enable 25 MHz tao tu clock 100 MHz.

## 2. Ban phim tren board
- BTN0: trai, quay vong trong hang.
- BTN1: phai, quay vong trong hang.
- BTN2: xuong 1 hang, hang cuoi quay ve hang dau.
- BTN3: lat/chon the.
- SW0: bat len 1 de reset, tat ve 0 de choi.

## 3. Phan cung
- Board: Arty A7-35T / FPGA XC7A35TICSG324-1L.
- 1 module Digilent Pmod VGA, cam dung **2 cong JB va JC**.
- Cap VGA + man hinh VGA co ho tro tin hieu 640x480 ~59.52 Hz.
- Clock 100 MHz noi san tren board, khong can dung Clocking Wizard.
- Luu y: Kit Arty A7-35T KHONG co cong VGA tich hop. Khong noi truc tiep VGA vao chan FPGA!

## 4. Mo project bang Vivado 2022.2
**Cach A: dung script Tcl**
1. Giai nen zip, de folder tai noi khong co ky tu dac biet, vi du `C:/FPGA_Memory_Game_Arty_A7`.
2. Vivado -> Tools -> Run Tcl Script -> chon `create_project.tcl`.
3. Kiem tra Sources -> top; Simulation Sources -> tb_memory_game.
4. Flow Navigator -> Run Simulation -> Run Behavioral Simulation.
5. Trong Tcl Console của cửa sổ Simulation, chạy `run 1 us` (hoặc Run For 1 us). Kiểm tra không có lỗi assertion và tìm thông báo `PASS: mismatch hides, matching cards remain, score updates`.
   Không dùng Run All vì clock của testbench chạy liên tục.
6. Run Synthesis -> Run Implementation -> Generate Bitstream -> Program Device.

**Cach B: Tao RTL Project**
- Chon Parts: `xc7a35ticsg324-1L` (neu khong co board file).
- Add Sources 6 file trong `src/`; Add Constraints `constraints/arty_a7_memory.xdc`.
- Add Simulation Sources `sim/tb_memory_game.vhd`.
- Set `top.vhd` la Top cho Design Sources; `tb_memory_game.vhd` Top cho Simulation Sources.

## 5. Ket qua testbench
- Chon index 0 va 1 (sai cap) -> hai the up lai, score = 0.
- Chon index 0 va index 11 (dung cap, deu co ID=0) -> giu mo, score = 1.
- Testbench dat `HOLD_CYCLES=8` cho mo phong nhanh. Khi nap phan cung `top.vhd` dung `HOLD_CYCLES=100000000` (1 giay).

### Waveform thực tế (Vivado Behavioral Simulation)

![Waveform Testbench Memory Game](figures/waveform_memory_game.png)

- Ghép sai: `opened` chuyển `0001 → 0003 → 0000`; `matched = 0000`, `pairs = 0` (khoảng 185 ns).
- Ghép đúng: `opened = 0801`, `matched = 0801`, `pairs = 1` (khoảng 455 ns).
- `0801` ở hệ hexa là mặt nạ bit 0 và bit 11. `won = 0` vì chưa đủ 8 cặp.
- Ảnh chỉ minh chứng waveform, không hiển thị thông báo PASS trong console. Testbench kiểm tra logic trò chơi với hai ca trên, không kiểm tra toàn bộ VGA hoặc đủ 8 cặp.

## 6. Giai thich tung file
- `memory_pkg.vhd`: mang CARD_MAP co 8 cap gia tri 0..7.
- `vga_controller.vhd`: horizontal/vertical counter, HSYNC, VSYNC, video_on.
- `button_debounce.vhd`: dong bo + loc doi phim + mot xung moi lan an.
- `memory_game.vhd`: FSM WAIT_FIRST, WAIT_SECOND, SHOW_PAIR, WON; open_mask va matched_mask.
- `game_renderer.vhd`: ve 16 hinh chu nhat, vien, mau, chu so 7 doan, thanh tien do.
- `top.vhd`: noi cac module, reset va LED.
- `tb_memory_game.vhd`: kiem tra dung/sai bang assert.

## 7. Cac han che cua ban V1 va huong nang cap
- Chua co xao tron ngau nhien khi Restart: CARD_MAP hien tai co dinh.
- Chua co bo dem luot di va bo dem thoi gian len VGA (thanh tien do hien so cap).
- Chua co ten game, chu viet va icon dep: de tang cap can ROM font/sprite.
- VGA dung 25.000 MHz thay cho 25.175 MHz danh dinh cua 640x480@60 Hz. Da so man hinh thong thuong ho tro, nhung can thu tren man hinh thuc te. Neu monitor khong nhan hinh, dung Clocking Wizard tao clock 25.175 MHz va dieu chinh VGA Controller theo mien clock moi.
- Mã nguồn RTL, XDC và testbench được giữ nguyên như phiên bản dự án đã dùng để mô phỏng. Khi tạo lại project, kiểm tra Simulation và Synthesis trên Vivado.

## 8. Tham khao xac minh mapping
Digilent Pmod VGA Demo: https://github.com/Digilent/Arty-A7-35-Pmod-VGA
Digilent XDC: https://github.com/Digilent/Arty-A7-35-Pmod-VGA/blob/master/src/constraints/Arty_Master.xdc
