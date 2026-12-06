module tb_REQ_SEL_LOW;
  localparam W = 8;
  reg  [W-1:0] in0, in1;
  reg          sel;
  wire [W-1:0] dout;

  dp_mux2es #(.SIZE(W)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  task automatic apply_check(input [W-1:0] a, input [W-1:0] b, input s);
    begin
      in0 = a; in1 = b; sel = s;
      #5;
      if (dout !== (s ? b : a))
        $fatal(1, "FAIL: [REQ_SEL_LOW] sel=%b in0=%h in1=%h dout=%h expected=%h",
               s, a, b, dout, (s ? b : a));
      #5;
    end
  endtask

  integer i;
  reg [W-1:0] r0, r1;

  initial begin
    // distinct data, sel low
    apply_check(8'h00, 8'hFF, 1'b0);
    apply_check(8'hFF, 8'h00, 1'b0);
    apply_check(8'hA5, 8'h5A, 1'b0);
    apply_check(8'h5A, 8'hA5, 1'b0);
    apply_check(8'h01, 8'h80, 1'b0);
    apply_check(8'h80, 8'h01, 1'b0);
    // same data, sel low
    apply_check(8'h00, 8'h00, 1'b0);
    apply_check(8'hFF, 8'hFF, 1'b0);
    apply_check(8'h3C, 8'h3C, 1'b0);
    // random distinct
    for (i = 0; i < 200; i = i + 1) begin
      r0 = $urandom;
      r1 = $urandom;
      if (r1 == r0) r1 = ~r0;
      apply_check(r0, r1, 1'b0);
    end
    // random same
    for (i = 0; i < 50; i = i + 1) begin
      r0 = $urandom;
      apply_check(r0, r0, 1'b0);
    end
    // in0 changes while sel low; in1 toggling must not affect dout
    sel = 0; in0 = 8'h11; in1 = 8'h22; #5;
    for (i = 0; i < 20; i = i + 1) begin
      in1 = $urandom; #5;
      if (dout !== in0)
        $fatal(1, "FAIL: [REQ_SEL_LOW] dout affected by in1 change");
      in0 = $urandom; #5;
      if (dout !== in0)
        $fatal(1, "FAIL: [REQ_SEL_LOW] dout did not follow in0 change");
    end
    // sel 1 -> 0 transition returns to in0
    apply_check(8'hC3, 8'h3C, 1'b1);
    apply_check(8'hC3, 8'h3C, 1'b0);

    $display("PASS: [REQ_SEL_LOW]");
    $finish;
  end
endmodule
