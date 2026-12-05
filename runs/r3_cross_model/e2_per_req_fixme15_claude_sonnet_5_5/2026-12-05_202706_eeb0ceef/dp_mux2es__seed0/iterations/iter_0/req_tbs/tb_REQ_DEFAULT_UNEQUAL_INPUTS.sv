module tb_REQ_DEFAULT_UNEQUAL_INPUTS;
  reg [7:0] in0, in1;
  reg sel;
  wire [7:0] dout;
  reg in0_1, in1_1;
  wire dout_1;

  dp_mux2es #(.SIZE(8)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));
  dp_mux2es #(.SIZE(1)) dut1 (.dout(dout_1), .in0(in0_1), .in1(in1_1), .sel(sel));

  task automatic chk(input [7:0] a, input [7:0] b, input s);
    begin
      // legal select first
      sel = 1'b0; in0 = a; in1 = b; in0_1 = a[0]; in1_1 = b[0];
      #5;
      if (dout !== a) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] sel=0 baseline mismatch");
      sel = 1'b1; #5;
      if (dout !== b) $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] sel=1 baseline mismatch");
      sel = s; #5;
      if (dout !== 8'bxxxxxxxx)
        $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] dout not all X for sel=%b in0=%h in1=%h dout=%b", s, a, b, dout);
      if (a[0] !== b[0] && dout_1 !== 1'bx)
        $fatal(1, "FAIL: [REQ_DEFAULT_UNEQUAL_INPUTS] 1-bit dout not X for sel=%b", s);
    end
  endtask

  integer i, k;
  reg [7:0] ra, rb;
  reg s;

  initial begin
    for (k = 0; k < 2; k = k + 1) begin
      s = (k == 0) ? 1'bx : 1'bz;
      chk(8'h00, 8'hFF, s);
      chk(8'hFF, 8'h00, s);
      chk(8'hAA, 8'h55, s);
      chk(8'h55, 8'hAA, s);
      chk(8'h01, 8'h00, s);
      chk(8'h80, 8'h00, s);
      chk(8'h00, 8'h01, s);
      chk(8'h12, 8'h13, s);
      for (i = 0; i < 40; i = i + 1) begin
        ra = $urandom;
        rb = $urandom;
        if (ra == rb) rb = ~ra;
        // keep bit0 differing for the 1-bit instance check
        if (ra[0] == rb[0]) rb[0] = ~ra[0];
        chk(ra, rb, s);
      end
    end
    $display("PASS: [REQ_DEFAULT_UNEQUAL_INPUTS]");
    $finish;
  end
endmodule
