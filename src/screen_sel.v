`ifndef SCREEN_SEL
`define SCREEN_SEL

module screen_sel (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [9:0] pix_x,
    input  wire [9:0] pix_y,
    input  wire       video_active,
    input  wire       inp_u,      // ui_in[0]
    input  wire       inp_d,      // ui_in[1]
    input  wire       inp_l,      // ui_in[2]
    input  wire       inp_r,      // ui_in[3]
    input  wire       inp_sel,    // ui_in[4]
    input  wire       inp_rst,    // ui_in[5], already synchronized in main
    input  wire       inp_start,  // ui_in[6], only after the title screen
    input  wire       inp_stop,   // ui_in[7]
    output wire [1:0] R,
    output wire [1:0] G,
    output wire [1:0] B,
    output wire       audio
);

  // ---- Grid: 32 columns x 4 rows, cells 16 x 80 pixels ----
  reg [9:0] cur_x;           // where the box is (driven by the buttons)
  reg [9:0] cur_y;
  wire [3:0] cell_x = (pix_x[3:0]);           // 16-pixel-wide cells
  wire [1:0] pix_row = (pix_y < 10'd80)  ? 2'd0 :
                       (pix_y < 10'd160) ? 2'd1 :
                       (pix_y < 10'd240) ? 2'd2 : 2'd3;   // ligne dessinée (0..3)
  wire [9:0] row_top = (pix_row == 2'd0) ? 10'd0  :
                       (pix_row == 2'd1) ? 10'd80 :
                       (pix_row == 2'd2) ? 10'd160 : 10'd240;
  wire [9:0] cell_y_full = pix_y - row_top;
  wire [6:0] cell_y = cell_y_full[6:0];               // 0..79 inside the cell
  wire [4:0] cur_col = cur_x[8:4];      // colonne du curseur (0..31)
  wire [1:0] cur_row = (cur_y == 10'd0)  ? 2'd0 :
                       (cur_y == 10'd80) ? 2'd1 :
                       (cur_y == 10'd160) ? 2'd2 : 2'd3;   // ligne du curseur (0..3)
  wire [4:0] pix_col = pix_x[8:4];      // colonne dessinée   (0..31)
  wire in_grid = (pix_x < 10'd512) && (pix_y < 10'd320);   // 32 x 4 cells
  wire frame_start = (pix_x == 10'd0) && (pix_y == 10'd0);   // once per frame

  reg [4:0] grid_mem [0:127];
  reg       clearing;        // 1 pendant qu'on vide la mémoire
  reg [6:0] clr_addr;        // case en train d'être vidée
  // ---- Playback ----
  reg       playing;
  reg [1:0] st_sync, sp_sync;   // synchronizers for start / stop
  reg [3:0] tempo_cnt;          // counts frames: 15 frames = 1 step (4 notes/s)
  reg [4:0] play_col;           // playhead column (0..31)
  reg [4:0] col_notes [0:3];    // the 4 notes of the playhead column
  reg [1:0] arp_idx;            // which of the 4 notes is sounding now
  reg [4:0] cur_note;           // note of the cursor cell (copied by the screen)

  always @(posedge clk) begin
   if (!rst_n) begin
      playing   <= 1'b0;
      st_sync   <= 2'b00;  sp_sync <= 2'b00;
      tempo_cnt <= 4'd0;
      play_col  <= 5'd0;
      arp_idx   <= 2'd0;
   end else begin
      st_sync <= {st_sync[0], inp_start};
      sp_sync <= {sp_sync[0], inp_stop};

      if (sp_sync[1]) begin                       // stop
         playing <= 1'b0;
      end
      else if (st_sync[1] && !playing) begin      // start: from the first cell
         playing   <= 1'b1;
         play_col  <= 5'd0;
         tempo_cnt <= 4'd0;
      end
      else if (playing && frame_start) begin      // once per frame
         if (tempo_cnt == 4'd14) begin            // every 15 frames: next cell
            tempo_cnt <= 4'd0;
            play_col <= play_col + 5'd1;          // 32 columns: wraps by itself
         end else begin
            tempo_cnt <= tempo_cnt + 4'd1;
         end
      end

      // Free trick: copy the 4 notes while the screen draws the playhead column
      if (video_active && in_grid && pix_col == play_col)
         col_notes[pix_row] <= grid_mem[{pix_row, pix_col}];

      // Same trick for the cursor cell: no second memory read for "select"
      if (video_active && in_grid && pix_col == cur_col && pix_row == cur_row)
         cur_note <= grid_mem[{pix_row, pix_col}];

      // Arpeggio: next note every frame, skip empty cells quickly
      if (frame_start || col_notes[arp_idx] == 5'd0)
         arp_idx <= arp_idx + 2'd1;               // 4 rows: wraps by itself
   end
  end

  reg [1:0] u_sync, d_sync, l_sync, r_sync, sel_sync;   // synchroniseurs pour les entrées externes
  reg       u_prev, d_prev, l_prev, r_prev, sel_prev;   // valeur au cycle précédent

  wire u_rise = u_sync[1] & ~u_prev;
  wire d_rise = d_sync[1] & ~d_prev;
  wire l_rise = l_sync[1] & ~l_prev;
  wire r_rise = r_sync[1] & ~r_prev;
  wire sel_rise = sel_sync[1] & ~sel_prev;

  always @(posedge clk) begin
     if (!rst_n || inp_rst) begin
        clearing <= 1'b1;          // on videra la mémoire juste après le reset
        clr_addr <= 7'd0;
        cur_x  <= 0;  cur_y  <= 0;
        sel_prev <= 0;
        u_prev <= 0;  d_prev <= 0;  l_prev <= 0;  r_prev <= 0;
     end else begin
        // 2 bascules en série : évite la métastabilité sur un bouton asynchrone
        u_sync <= {u_sync[0], inp_u};
        d_sync <= {d_sync[0], inp_d};
        l_sync <= {l_sync[0], inp_l};
        r_sync <= {r_sync[0], inp_r};
        sel_sync <= {sel_sync[0], inp_sel};
        u_prev <= u_sync[1];
        d_prev <= d_sync[1];
        l_prev <= l_sync[1];
        r_prev <= r_sync[1];
        sel_prev <= sel_sync[1];

        if (u_rise && cur_y >= 10'd80)
            cur_y <= cur_y - 10'd80;              // up = smaller y
        else if (d_rise && cur_y < 10'd240)
            cur_y <= cur_y + 10'd80;
        else if (l_rise && cur_x >= 10'd16)
            cur_x <= cur_x - 10'd16;
        else if (r_rise && cur_x < 10'd496)
            cur_x <= cur_x + 10'd16;
        if (clearing) begin                       // une case vidée par cycle
            grid_mem[clr_addr] <= 5'd0;
            clr_addr <= clr_addr + 7'd1;
            if (clr_addr == 7'd127)
                clearing <= 1'b0;
        end
        else if (sel_rise) begin
            grid_mem[{cur_row, cur_col}] <= (cur_note == 5'd24) ? 5'd1 : cur_note + 5'd1;
        end
    end
  end

  // ---------------- Sound ----------------
  wire [4:0] arp_note = playing ? col_notes[arp_idx] : 5'd0;   // 0 = silence

  note_tone tone_gen (
    .out  (audio),
    .clk  (clk),
    .reset(~rst_n),
    .note (arp_note)
  );

  // ---------------- Drawing ----------------
  wire in_box    = pix_x >= cur_x       && pix_x < cur_x + 10'd16
                && pix_y >= cur_y       && pix_y < cur_y + 10'd80;

  wire inner_box = pix_x >= cur_x + 10'd2 && pix_x < cur_x + 10'd14
                && pix_y >= cur_y + 10'd4 && pix_y < cur_y + 10'd76;

  wire border    = in_box && !inner_box;
  wire play_border = playing && in_grid && pix_col == play_col
                  && (cell_x < 4'd2 || cell_x >= 4'd14 || cell_y < 7'd4 || cell_y >= 7'd76);

  wire grid_line = in_grid && ((cell_x == 0) || (cell_y == 0));
  wire in_digit = cell_x >= 4'd4  && cell_x < 4'd12
               && cell_y >= 7'd36 && cell_y < 7'd44;      // 8x8 digit, not scaled

  wire [3:0] dx = cell_x - 4'd4;    // 0..7 inside the digit
  wire [6:0] dy = cell_y - 7'd36;   // 0..7 inside the digit

  wire [2:0] dig_col = dx[2:0];     // 0..7 : column of the 8x8 digit
  wire [2:0] dig_row = dy[2:0];     // 0..7 : row of the 8x8 digit

  wire [5:0] rgb;
  wire octave, empty;

  note_color nc (
    .note(in_grid ? grid_mem[{pix_row, pix_col}] : 5'd0),
    .rgb   (rgb),
    .octave(octave),
    .empty (empty)
  );

  reg [7:0] digit_bits;
  always @(*) begin
    case ({octave, dig_row})
      // "1"
      {1'b0, 3'd0}: digit_bits = 8'b00011000;
      {1'b0, 3'd1}: digit_bits = 8'b00111000;
      {1'b0, 3'd2}: digit_bits = 8'b01111000;
      {1'b0, 3'd3}: digit_bits = 8'b00011000;
      {1'b0, 3'd4}: digit_bits = 8'b00011000;
      {1'b0, 3'd5}: digit_bits = 8'b00011000;
      {1'b0, 3'd6}: digit_bits = 8'b01111110;
      // "2"
      {1'b1, 3'd0}: digit_bits = 8'b00111100;
      {1'b1, 3'd1}: digit_bits = 8'b01100110;
      {1'b1, 3'd2}: digit_bits = 8'b00000110;
      {1'b1, 3'd3}: digit_bits = 8'b00001100;
      {1'b1, 3'd4}: digit_bits = 8'b00110000;
      {1'b1, 3'd5}: digit_bits = 8'b01100000;
      {1'b1, 3'd6}: digit_bits = 8'b01111110;
      default:      digit_bits = 8'b00000000;   // row 7: empty
    endcase
  end

  wire digit_pixel = in_digit && !empty && digit_bits[7 - dig_col];

  assign R = (!video_active || !in_grid) ? 2'b00 : border ? 2'b10 : play_border ? 2'b11 : digit_pixel ? 2'b00 : grid_line ? 2'b00 : !empty ? rgb[5:4] : 2'b11;
  assign G = (!video_active || !in_grid) ? 2'b00 : border ? 2'b10 : play_border ? 2'b00 : digit_pixel ? 2'b00 : grid_line ? 2'b00 : !empty ? rgb[3:2] : 2'b11;
  assign B = (!video_active || !in_grid) ? 2'b00 : border ? 2'b10 : play_border ? 2'b00 : digit_pixel ? 2'b00 : grid_line ? 2'b00 : !empty ? rgb[1:0] : 2'b11;

endmodule
`endif
