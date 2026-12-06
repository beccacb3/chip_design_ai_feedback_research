module tb_REQ_DEFAULT_EQUAL_INPUTS;
  localparam W = 8;
  reg [W-1:0] in0, in1;
  reg sel;
  wire [W-1:0] dout;

  dp_mux2es #(.SIZE(W)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  task automatic chk(input [W-1:0] v, input s, input [127:0] name);
    begin
      in0 = v; in1 = v; sel = s;
      #1;
      if (dout !== v)
        $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] %0s sel=%b in=%h dout=%h", name, s, v, dout);
    end
  endtask

  task automatic run(input [W-1:0] v);
    begin
      chk(v, 1'b0, "sel0");
      chk(v, 1'bx, "selx_from0");
      chk(v, 1'b1, "sel1");
      chk(v, 1'bz, "selz_from1");
      chk(v, 1'bx, "selx_from_z");
      chk(v, 1'bz, "selz_from_x");
    end
  endtask

  integer i;
  reg [W-1:0] pats [0:5];
  initial begin
    pats[0] = 8'h00; pats[1] = 8'hFF; pats[2] = 8'hA5;
    pats[3] = 8'h5A; pats[4] = 8'h01; pats[5] = 8'h80;
    for (i = 0; i < 6; i = i + 1) run(pats[i]);
    for (i = 0; i < 20; i = i + 1) run($random);
    // Change data while sel stays X/Z; output must follow
    sel = 1'bx; in0 = 8'h12; in1 = 8'h12; #1;
    if (dout !== 8'h12) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] x hold 1");
    in0 = 8'h34; in1 = 8'h34; #1;
    if (dout !== 8'h34) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] x follow");
    sel = 1'bz; in0 = 8'h77; in1 = 8'h77; #1;
    if (dout !== 8'h77) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] z follow");
    $display("PASS: [REQ_DEFAULT_EQUAL_INPUTS]");
    $finish;
  end
endmodule
