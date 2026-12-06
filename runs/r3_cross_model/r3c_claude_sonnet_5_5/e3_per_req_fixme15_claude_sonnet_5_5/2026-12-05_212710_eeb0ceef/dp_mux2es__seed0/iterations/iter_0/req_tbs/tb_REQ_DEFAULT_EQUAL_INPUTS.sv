module tb_REQ_DEFAULT_EQUAL_INPUTS;
  localparam SIZE = 8;
  reg [SIZE-1:0] in0, in1;
  reg sel;
  wire [SIZE-1:0] dout;

  dp_mux2es #(.SIZE(SIZE)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  task automatic check(input [SIZE-1:0] exp, input [255:0] name);
    begin
      #5;
      if (dout !== exp)
        $fatal(1, "FAIL: [REQ_DEFAULT_EQUAL_INPUTS] %0s: sel=%b in0=%h in1=%h dout=%h exp=%h",
               name, sel, in0, in1, dout, exp);
    end
  endtask

  task automatic run_equal(input [SIZE-1:0] v);
    begin
      in0 = v; in1 = v;
      sel = 1'bx; check(v, "sel_x_equal");
      sel = 1'b0; check(v, "sel_0_equal");
      sel = 1'bz; check(v, "sel_z_equal");
      sel = 1'b1; check(v, "sel_1_equal");
      sel = 1'bx; check(v, "sel_x_equal_again");
    end
  endtask

  integer i;
  reg [SIZE-1:0] pats [0:5];

  initial begin
    pats[0] = 8'h00; pats[1] = 8'hFF; pats[2] = 8'hA5;
    pats[3] = 8'h5A; pats[4] = 8'h01; pats[5] = 8'h80;
    in0 = 0; in1 = 0; sel = 0;
    #5;
    for (i = 0; i < 6; i = i + 1) run_equal(pats[i]);
    for (i = 0; i < 40; i = i + 1) run_equal($random);

    // sanity: defined sel with differing inputs
    in0 = 8'h3C; in1 = 8'hC3;
    sel = 0; check(8'h3C, "sel0_diff");
    sel = 1; check(8'hC3, "sel1_diff");

    // transition from defined sel to x with equal inputs
    in0 = 8'h77; in1 = 8'h77; sel = 0; check(8'h77, "pre");
    sel = 1'bx; check(8'h77, "trans_x");
    sel = 1; in0 = 8'h11; in1 = 8'h11; #1;
    sel = 1'bz; check(8'h11, "trans_z");

    $display("PASS: [REQ_DEFAULT_EQUAL_INPUTS]");
    $finish;
  end
endmodule
