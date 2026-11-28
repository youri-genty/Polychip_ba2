`default_nettype none

// =====================================================================
//  tt_um_polychips (top module): only connects the parts together.
//    - hvsync_generator : VGA timing (shared by both screens)
//    - start_screen     : title screen (shown until START is pressed)
//    - screen_sel       : the grid (edit notes, play, sound)
//
//  Pins:
//    ui_in[0..3] = up, down, left, right   ui_in[4] = select
//    ui_in[5]    = clear grid              ui_in[6] = START   ui_in[7] = STOP
//    uo_out      = VGA (TinyVGA Pmod)      uio[7]   = audio (TT Audio Pmod)
// =====================================================================

module tt_um_polychips (
  input  wire [7:0] ui_in,
  output wire [7:0] uo_out,
  input  wire [7:0] uio_in,
  output wire [7:0] uio_out,
  output wire [7:0] uio_oe,
  input  wire       ena,
  input  wire       clk,      // 25.175 MHz
  input  wire       rst_n     // reset when 0
);

  // ---- VGA timing ----
  wire hsync, vsync, video_active;
  wire [9:0] pix_x, pix_y;

  hvsync_generator vga (
    .clk(clk),
    .reset(~rst_n),
    .hsync(hsync),
    .vsync(vsync),
    .display_on(video_active),
    .hpos(pix_x),
    .vpos(pix_y)
  );

  // ---- Synchronizers for the buttons used here ----
  reg [1:0] start_sync, clr_sync;
  always @(posedge clk) begin
    if (!rst_n) begin
      start_sync <= 2'b00;
      clr_sync   <= 2'b00;
    end else begin
      start_sync <= {start_sync[0], ui_in[6]};
      clr_sync   <= {clr_sync[0],   ui_in[5]};
    end
  end
  wire start_btn = start_sync[1];
  wire clr_btn   = clr_sync[1];

  // ---- Title screen until START is pressed once ----
  // started : we left the title screen
  // armed   : START was released after that, so the next press plays music
  reg started, armed;
  always @(posedge clk) begin
    if (!rst_n) begin
      started <= 1'b0;
      armed   <= 1'b0;
    end else begin
      if (start_btn)              started <= 1'b1;
      if (started && !start_btn)  armed   <= 1'b1;
    end
  end

  wire [1:0] start_R, start_G, start_B;

  start_screen start (
    .clk(clk),
    .rst_n(rst_n),
    .pix_x(pix_x),
    .pix_y(pix_y),
    .video_active(video_active),
    .R(start_R),
    .G(start_G),
    .B(start_B)
  );

  // ---- Grid (edit + play + sound) ----
  wire [1:0] grid_R, grid_G, grid_B;
  wire       audio;

  screen_sel grid (
    .clk(clk),
    .rst_n(rst_n),
    .pix_x(pix_x),
    .pix_y(pix_y),
    .video_active(video_active),
    .inp_u(ui_in[0]),
    .inp_d(ui_in[1]),
    .inp_l(ui_in[2]),
    .inp_r(ui_in[3]),
    .inp_sel(ui_in[4]),
    .inp_rst(clr_btn),
    .inp_start(start_btn & armed),   // the first START only leaves the title
    .inp_stop(ui_in[7]),
    .R(grid_R),
    .G(grid_G),
    .B(grid_B),
    .audio(audio)
  );

  // ---- Pick the screen ----
  wire [1:0] R = started ? grid_R : start_R;
  wire [1:0] G = started ? grid_G : start_G;
  wire [1:0] B = started ? grid_B : start_B;

  // ---- Pins ----
  assign uo_out  = {hsync, B[0], G[0], R[0], vsync, B[1], G[1], R[1]};
  assign uio_out = {audio, 7'b0};
  assign uio_oe  = 8'b1000_0000;

  wire _unused_ok = &{ena, uio_in};

endmodule
