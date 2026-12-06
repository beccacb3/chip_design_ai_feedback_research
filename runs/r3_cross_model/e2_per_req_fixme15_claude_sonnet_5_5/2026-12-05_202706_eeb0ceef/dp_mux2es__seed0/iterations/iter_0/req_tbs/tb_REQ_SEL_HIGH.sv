module tb_REQ_SEL_HIGH;
  localparam W = 8;
  reg [W-1:0] in0, in1;
  reg sel;
  wire [W-1:0] dout;
  integer i;

  dp_mux2es #(.SIZE(W)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  task automatic apply(input [W-1:0] a, input [W-1:0] b);
    begin
      in0 = a; in1 = b; sel = 1'b1;
      #1;
      if (dout !== b)
        $fatal(1, "FAIL: [REQ_SEL_HIGH] sel=1 in0=%h in1=%h dout=%h expected %h", a, b, dout, b);
    end
  endtask

  initial begin
    in0 = 0; in1 = 0; sel = 0;
    #1;
    // distinct data
    apply(8'h00, 8'hFF);
    apply(8'hFF, 8'h00);
    apply(8'hAA, 8'h55);
    apply(8'h55, 8'hAA);
    apply(8'h12, 8'h34);
    apply(8'h01, 8'h80);
    // same data
    apply(8'h00, 8'h00);
    apply(8'hFF, 8'hFF);
    apply(8'hA5, 8'hA5);
    // in1 changes alone
    for (i = 0; i < 8; i = i + 1) apply(8'h3C, 8'h01 << i);
    // in0 changes alone, dout must stay in1
    for (i = 0; i < 8; i = i + 1) apply(8'h01 << i, 8'hC3);
    // random
    for (i = 0; i < 200; i = i + 1) apply($random, $random);
    // sel toggled 0 -> 1 transitions to in1
    for (i = 0; i < 20; i = i + 1) begin
      in0 = $random; in1 = $random; sel = 0;
      #1;
      if (dout !== in0)
        $fatal(1, "FAIL: [REQ_SEL_HIGH] sel=0 sanity dout=%h expected %h", dout, in0);
      sel = 1;
      #1;
      if (dout !== in1)
        $fatal(1, "FAIL: [REQ_SEL_HIGH] after sel rise dout=%h expected %h", dout, in1);
    end
    $display("PASS: [REQ_SEL_HIGH]");
    $finish;
  end
endmodule
