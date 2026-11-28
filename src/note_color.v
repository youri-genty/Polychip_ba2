`ifndef NOTE_COLOR_V
`define NOTE_COLOR_V


module note_color (
    input wire [4:0] note,
    output reg [5:0] rgb,
    output wire octave,
    output wire empty
);

assign empty = (note == 5'd0);
assign       octave  = (note > 5'd12);                    // 1 = second octave
wire [4:0] semi5    = octave ? note - 5'd13 : note - 5'd1;  // 0..11
wire [3:0] semitone = semi5[3:0];

always@(*) begin
    case(semitone)
        4'd0:  rgb = 6'b00_01_11;   // do   blue          ← line 18
        4'd1:  rgb = 6'b01_10_11;   // do#  sky blue
        4'd2:  rgb = 6'b01_11_11;   // re   light cyan
        4'd3:  rgb = 6'b00_10_01;   // re#  teal green
        4'd4:  rgb = 6'b00_11_00;   // mi   green
        4'd5:  rgb = 6'b11_11_00;   // fa   yellow
        4'd6:  rgb = 6'b11_11_10;   // fa#  pale yellow
        4'd7:  rgb = 6'b11_10_00;   // sol  orange
        4'd8:  rgb = 6'b10_01_01;   // sol# brick red
        4'd9:  rgb = 6'b11_00_00;   // la   red
        4'd10: rgb = 6'b11_00_10;   // la#  pink-magenta
        4'd11: rgb = 6'b11_10_11;   // si   light pink    ← line 29
        default: rgb= 6'b00_00_00;
    endcase
end
endmodule
`endif
