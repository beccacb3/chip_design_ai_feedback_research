module tb_REQ_DEFAULT_EQUAL_INPUTS;
  localparam W = 8;
  reg  [W-1:0] in0, in1;
  reg          sel;
  wire [W-1:0] dout;
  integer i, k;
  reg [W-1:0] v;

  dp_mux2es #(.SIZE(W)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  task automatic check_eq(input reg s, input [W-1:0] val, input [255:0] name);
    begin
      sel = s;
      in0 = val;
      in1 = val;
      #5;
      if (dout !== val)
        $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] %0s sel=%b in=%h dout=%h", name, s, val, dout);
    end
  endtask

  initial begin
    in0 = 0; in1 = 0; sel = 1'b0;
    #5;
    // Sanity: normal selection works
    in0 = 8'hA5; in1 = 8'h5A; sel = 0; #5;
    if (dout !== 8'hA5) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] sel=0 select in0");
    sel = 1; #5;
    if (dout !== 8'h5A) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] sel=1 select in1");

    // Directed patterns
    for (k = 0; k < 2; k = k + 1) begin
      check_eq(1'bx, 8'h00, "x_zeros");
      check_eq(1'bx, 8'hFF, "x_ones");
      check_eq(1'bx, 8'hAA, "x_alt");
      check_eq(1'bx, 8'h55, "x_alt2");
      check_eq(1'bz, 8'h00, "z_zeros");
      check_eq(1'bz, 8'hFF, "z_ones");
      check_eq(1'bz, 8'hAA, "z_alt");
      check_eq(1'bz, 8'h55, "z_alt2");
    end

    // Random values, and transitions from defined sel into undefined sel
    for (i = 0; i < 100; i = i + 1) begin
      v = $random;
      sel = i[0]; in0 = v; in1 = ~v; #2;
      check_eq(1'bx, v, "rand_x");
      sel = i[0]; in0 = v; in1 = ~v; #2;
      check_eq(1'bz, v, "rand_z");
    end

    // Equal inputs change while sel stays X
    sel = 1'bx;
    for (i = 0; i < 20; i = i + 1) begin
      v = $random;
      in0 = v; in1 = v; #5;
      if (dout !== v) $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] dynamic x change");
    end

    $display("PASS: [REQ_DEFAULT_EQUAL_INPUTS]");
    $finish;
  end
endmodule
