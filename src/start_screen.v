// Start screen: "ADELE ADELE / REVOLUTION" + flashing START button.
// Sub-module: main tells it which pixel the beam is on, it answers with a colour.
module start_screen(
  input  wire       clk,
  input  wire       rst_n,
  input  wire [9:0] pix_x,
  input  wire [9:0] pix_y,
  input  wire       video_active,
  output wire [1:0] R,
  output wire [1:0] G,
  output wire [1:0] B
);
   
  // 2 bits that change every 32 pixels across and down → 4 colors
  reg [6:0] frame_count;
  wire [1:0] tile = {pix_y[5], pix_x[5]} + frame_count[6:5];
  always @(posedge clk) begin
    if (!rst_n)
      frame_count <= 0;
    else if (pix_x == 0 && pix_y == 480)   // once per frame
      frame_count <= frame_count + 1;
  end

  wire boxes1 = (tile == 2'd0);
  wire boxes2 = (tile == 2'd1);
  wire boxes3 = (tile == 2'd2);
  wire boxes4 = (tile == 2'd3);
  wire title_box = (pix_x >= 120 && pix_x < 520 && pix_y >= 120 && pix_y < 360);

  // ===== TEXT =====
  // Each letter is 8x8 pixels, scaled x4 -> 32x32 on screen.
  // Line 1 "ADELE ADELE": 11 letters, starts at x=144, y=168
  // Line 2 "REVOLUTION" : 10 letters, starts at x=160, y=216
  // Line 3 "START"      :  5 letters, starts at x=240, y=272 (on the button)

  wire [9:0] tx1 = pix_x - 10'd144;
  wire [9:0] ty1 = pix_y - 10'd168;
  wire [9:0] tx2 = pix_x - 10'd160;
  wire [9:0] ty2 = pix_y - 10'd216;
  wire [9:0] tx3 = pix_x - 10'd240;
  wire [9:0] ty3 = pix_y - 10'd272;

  wire in_line1 = (tx1 < 352) && (ty1 < 32);
  wire in_line2 = (tx2 < 320) && (ty2 < 32);
  wire in_line3 = (tx3 < 160) && (ty3 < 32);
  wire in_text  = in_line1 || in_line2 || in_line3;

  wire [1:0] line = in_line1 ? 2'd0 : in_line2 ? 2'd1 : 2'd2;
  wire [9:0] tx   = in_line1 ? tx1 : in_line2 ? tx2 : tx3;
  wire [9:0] ty   = in_line1 ? ty1 : in_line2 ? ty2 : ty3;
  wire [3:0] pos  = tx[8:5];   // which letter in the line
  wire [2:0] col  = tx[4:2];   // column inside the letter (0-7)
  wire [2:0] row  = ty[4:2];   // row inside the letter (0-7)

  // Which letter goes where
  // Codes: 0=space 1=A 2=D 3=E 4=L 5=R 6=V 7=O 8=U 9=T 10=I 11=N 12=S
  reg [3:0] glyph;
  always @(*) begin
    case ({line, pos})
      // line 1: A D E L E _ A D E L E
      6'd0:  glyph = 4'd1;
      6'd1:  glyph = 4'd2;
      6'd2:  glyph = 4'd3;
      6'd3:  glyph = 4'd4;
      6'd4:  glyph = 4'd3;
      6'd5:  glyph = 4'd0;
      6'd6:  glyph = 4'd1;
      6'd7:  glyph = 4'd2;
      6'd8:  glyph = 4'd3;
      6'd9:  glyph = 4'd4;
      6'd10: glyph = 4'd3;
      // line 2: R E V O L U T I O N
      6'd16: glyph = 4'd5;
      6'd17: glyph = 4'd3;
      6'd18: glyph = 4'd6;
      6'd19: glyph = 4'd7;
      6'd20: glyph = 4'd4;
      6'd21: glyph = 4'd8;
      6'd22: glyph = 4'd9;
      6'd23: glyph = 4'd10;
      6'd24: glyph = 4'd7;
      6'd25: glyph = 4'd11;
      // line 3: S T A R T
      6'd32: glyph = 4'd12;
      6'd33: glyph = 4'd9;
      6'd34: glyph = 4'd1;
      6'd35: glyph = 4'd5;
      6'd36: glyph = 4'd9;
      default: glyph = 4'd0;
    endcase
  end

  // The font: the pixels of each letter, row by row

  reg [7:0] row_bits;
  always @(*) begin
    case ({glyph, row})
      // A
      {4'd1, 3'd0}: row_bits = 8'b00111000;
      {4'd1, 3'd1}: row_bits = 8'b01101100;
      {4'd1, 3'd2}: row_bits = 8'b11000110;
      {4'd1, 3'd3}: row_bits = 8'b11000110;
      {4'd1, 3'd4}: row_bits = 8'b11111110;
      {4'd1, 3'd5}: row_bits = 8'b11000110;
      {4'd1, 3'd6}: row_bits = 8'b11000110;
      // D
      {4'd2, 3'd0}: row_bits = 8'b11111000;
      {4'd2, 3'd1}: row_bits = 8'b11001100;
      {4'd2, 3'd2}: row_bits = 8'b11000110;
      {4'd2, 3'd3}: row_bits = 8'b11000110;
      {4'd2, 3'd4}: row_bits = 8'b11000110;
      {4'd2, 3'd5}: row_bits = 8'b11001100;
      {4'd2, 3'd6}: row_bits = 8'b11111000;
      // E
      {4'd3, 3'd0}: row_bits = 8'b11111110;
      {4'd3, 3'd1}: row_bits = 8'b11000000;
      {4'd3, 3'd2}: row_bits = 8'b11000000;
      {4'd3, 3'd3}: row_bits = 8'b11111100;
      {4'd3, 3'd4}: row_bits = 8'b11000000;
      {4'd3, 3'd5}: row_bits = 8'b11000000;
      {4'd3, 3'd6}: row_bits = 8'b11111110;
      // L
      {4'd4, 3'd0}: row_bits = 8'b11000000;
      {4'd4, 3'd1}: row_bits = 8'b11000000;
      {4'd4, 3'd2}: row_bits = 8'b11000000;
      {4'd4, 3'd3}: row_bits = 8'b11000000;
      {4'd4, 3'd4}: row_bits = 8'b11000000;
      {4'd4, 3'd5}: row_bits = 8'b11000000;
      {4'd4, 3'd6}: row_bits = 8'b11111110;
      // R
      {4'd5, 3'd0}: row_bits = 8'b11111100;
      {4'd5, 3'd1}: row_bits = 8'b11000110;
      {4'd5, 3'd2}: row_bits = 8'b11000110;
      {4'd5, 3'd3}: row_bits = 8'b11111100;
      {4'd5, 3'd4}: row_bits = 8'b11011000;
      {4'd5, 3'd5}: row_bits = 8'b11001100;
      {4'd5, 3'd6}: row_bits = 8'b11000110;
      // V
      {4'd6, 3'd0}: row_bits = 8'b11000110;
      {4'd6, 3'd1}: row_bits = 8'b11000110;
      {4'd6, 3'd2}: row_bits = 8'b11000110;
      {4'd6, 3'd3}: row_bits = 8'b11000110;
      {4'd6, 3'd4}: row_bits = 8'b01101100;
      {4'd6, 3'd5}: row_bits = 8'b00111000;
      {4'd6, 3'd6}: row_bits = 8'b00010000;
      // O
      {4'd7, 3'd0}: row_bits = 8'b01111100;
      {4'd7, 3'd1}: row_bits = 8'b11000110;
      {4'd7, 3'd2}: row_bits = 8'b11000110;
      {4'd7, 3'd3}: row_bits = 8'b11000110;
      {4'd7, 3'd4}: row_bits = 8'b11000110;
      {4'd7, 3'd5}: row_bits = 8'b11000110;
      {4'd7, 3'd6}: row_bits = 8'b01111100;
      // U
      {4'd8, 3'd0}: row_bits = 8'b11000110;
      {4'd8, 3'd1}: row_bits = 8'b11000110;
      {4'd8, 3'd2}: row_bits = 8'b11000110;
      {4'd8, 3'd3}: row_bits = 8'b11000110;
      {4'd8, 3'd4}: row_bits = 8'b11000110;
      {4'd8, 3'd5}: row_bits = 8'b11000110;
      {4'd8, 3'd6}: row_bits = 8'b01111100;
      // T
      {4'd9, 3'd0}: row_bits = 8'b11111110;
      {4'd9, 3'd1}: row_bits = 8'b00111000;
      {4'd9, 3'd2}: row_bits = 8'b00111000;
      {4'd9, 3'd3}: row_bits = 8'b00111000;
      {4'd9, 3'd4}: row_bits = 8'b00111000;
      {4'd9, 3'd5}: row_bits = 8'b00111000;
      {4'd9, 3'd6}: row_bits = 8'b00111000;
      // I
      {4'd10, 3'd0}: row_bits = 8'b01111100;
      {4'd10, 3'd1}: row_bits = 8'b00111000;
      {4'd10, 3'd2}: row_bits = 8'b00111000;
      {4'd10, 3'd3}: row_bits = 8'b00111000;
      {4'd10, 3'd4}: row_bits = 8'b00111000;
      {4'd10, 3'd5}: row_bits = 8'b00111000;
      {4'd10, 3'd6}: row_bits = 8'b01111100;
      // N
      {4'd11, 3'd0}: row_bits = 8'b11000110;
      {4'd11, 3'd1}: row_bits = 8'b11100110;
      {4'd11, 3'd2}: row_bits = 8'b11110110;
      {4'd11, 3'd3}: row_bits = 8'b11011110;
      {4'd11, 3'd4}: row_bits = 8'b11001110;
      {4'd11, 3'd5}: row_bits = 8'b11000110;
      {4'd11, 3'd6}: row_bits = 8'b11000110;
      // S
      {4'd12, 3'd0}: row_bits = 8'b01111100;
      {4'd12, 3'd1}: row_bits = 8'b11000110;
      {4'd12, 3'd2}: row_bits = 8'b11000000;
      {4'd12, 3'd3}: row_bits = 8'b01111100;
      {4'd12, 3'd4}: row_bits = 8'b00000110;
      {4'd12, 3'd5}: row_bits = 8'b11000110;
      {4'd12, 3'd6}: row_bits = 8'b01111100;
      default: row_bits = 8'b00000000;   // space and empty rows
    endcase
  end

  wire text_pixel = in_text && row_bits[7 - col];
  wire text_main  = text_pixel && !in_line3;   // ADELE ADELE / REVOLUTION
  wire text_start = text_pixel &&  in_line3;   // START

  // ===== START BUTTON =====
  // 192 x 48 box under the title, flashing about twice per second
  wire button_box = (pix_x >= 224 && pix_x < 416 && pix_y >= 264 && pix_y < 312);
  wire blink      = frame_count[5];
  wire btn_on     = button_box && blink;

  // On:  yellow button with black letters
  // Off: no button, yellow letters on the black box
  wire yellow_px  = (btn_on && !text_start) || (!btn_on && text_start);

  // ===== COLOURS (first match wins) =====
  assign R = !video_active ? 2'b00 :
             text_main     ? 2'b01 :
             yellow_px     ? 2'b11 :
             title_box     ? 2'b00 :
             boxes1        ? 2'b11 :
             boxes2        ? 2'b10 :
             boxes3        ? 2'b01 :
             boxes4        ? 2'b11 :
                             2'b11;

  assign G = !video_active ? 2'b00 :
             text_main     ? 2'b11 :
             yellow_px     ? 2'b11 :
             title_box     ? 2'b00 :
             boxes1        ? 2'b01 :
             boxes2        ? 2'b01 :
             boxes3        ? 2'b11 :
             boxes4        ? 2'b10 :
                             2'b11;

  assign B = !video_active ? 2'b00 :
             text_main     ? 2'b11 :
             yellow_px     ? 2'b00 :
             title_box     ? 2'b00 :
             boxes1        ? 2'b10 :
             boxes2        ? 2'b11 :
             boxes3        ? 2'b01 :
             boxes4        ? 2'b11 :
                             2'b11;

endmodule
