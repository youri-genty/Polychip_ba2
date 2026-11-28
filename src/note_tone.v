module note_tone(out, clk, reset, note);


  parameter WIDTH = 18;

  // Square wave for note 1..24 (0 = silence), clock = 25.175 MHz.
  // f = 25.175 MHz / (2 * (N + 1))   e.g. note 22 -> N = 28607 -> 440 Hz
  output out;


  
  input  clk, reset;
  input [4:0] note;
  
  reg out;
  reg [WIDTH-1 : 0] count;
  reg [17:0] N;      // half-period in clock cycles (fits in 18 bits)

 
  wire  clk, reset;


  always@(*) begin
    case(note)
        5'd1:  N = 96224;  // do2
        5'd2:  N = 90824;  // do#2
        5'd3:  N = 85726;  // re2
        5'd4:  N = 80915;  // re#2
        5'd5:  N = 76373;  // mi2
        5'd6:  N = 72087;  // fa2
        5'd7:  N = 68041;  // fa#2
        5'd8:  N = 64222;  // sol2
        5'd9:  N = 60617;  // sol#2
        5'd10: N = 57215;  // la2
        5'd11: N = 54004;  // la#2
        5'd12: N = 50973;  // si2
        5'd13: N = 48112;  // do3
        5'd14: N = 45411;  // do#3
        5'd15: N = 42863;  // re3
        5'd16: N = 40457;  // re#3
        5'd17: N = 38186;  // mi3
        5'd18: N = 36043;  // fa3
        5'd19: N = 34020;  // fa#3
        5'd20: N = 32110;  // sol3
        5'd21: N = 30308;  // sol#3
        5'd22: N = 28607;  // la3
        5'd23: N = 27001;  // la#3
        5'd24: N = 25486;  // si3
        default: N = 0;    // silence
    endcase

  end

  always @(posedge clk or posedge reset)
    if (reset) begin
      count <= 0;
      out <=0;
    end
    else if (N == 0) begin      // ← new
      count <= 0;
      out <= 0;
    end
    else if(count >=N) begin
      count <= 0;
      out <= ~out;
    end
    else begin
      count <= count + 1;
    end

endmodule // note_tone
