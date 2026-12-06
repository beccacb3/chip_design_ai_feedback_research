module tb_REQ_DEFAULT_UNEQUAL_INPUTS;
  localparam SIZE = 8;
  reg  [SIZE-1:0] in0, in1;
  reg sel;
  wire [SIZE-1:0] dout;

  dp_mux2es #(.SIZE(SIZE)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  task automatic check_x(input [SIZE-1:0] a, input [SIZE-1:0] b, input s, input [255:0] name);
    begin
      in0 = a; in1 = b; sel = s;
      #5;
      if (dout !== {SIZE{1'bx}})
        $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] dout not all X (%b) for in0=%b in1=%b sel=%b", dout, a, b, s);
    end
  endtask

  task automatic check_val(input [SIZE-1:0] a, input [SIZE-1:0] b, input s);
    begin
      in0 = a; in1 = b; sel = s;
      #5;
      if (dout !== (s ? b : a))
        $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] normal mux mismatch sel=%b dout=%b", s, dout);
    end
  endtask

  integer i;
  reg [SIZE-1:0] pa [0:5];
  reg [SIZE-1:0] pb [0:5];

  initial begin
    pa[0] = 8'h00; pb[0] = 8'hFF;
    pa[1] = 8'hA5; pb[1] = 8'h5A;
    pa[2] = 8'h00; pb[2] = 8'h01;
    pa[3] = 8'h80; pb[3] = 8'h00;
    pa[4] = 8'h12; pb[4] = 8'h13;
    pa[5] = 8'hFE; pb[5] = 8'hFF;

    check_val(8'h3C, 8'hC3, 1'b0);
    check_val(8'h3C, 8'hC3, 1'b1);

    for (i = 0; i < 6; i = i + 1) begin
      check_x(pa[i], pb[i], 1'bx, "x");
      check_x(pa[i], pb[i], 1'bz, "z");
      // swapped order
      check_x(pb[i], pa[i], 1'bx, "x");
      check_x(pb[i], pa[i], 1'bz, "z");
      // recovery to normal operation
      check_val(pa[i], pb[i], 1'b0);
      check_val(pa[i], pb[i], 1'b1);
    end

    // transition X -> Z with unequal inputs
    check_x(8'h0F, 8'hF0, 1'bx, "x");
    check_x(8'h0F, 8'hF0, 1'bz, "z");

    $display("PASS: [REQ_DEFAULT_UNEQUAL_INPUTS]");
    $finish;
  end
endmodule
