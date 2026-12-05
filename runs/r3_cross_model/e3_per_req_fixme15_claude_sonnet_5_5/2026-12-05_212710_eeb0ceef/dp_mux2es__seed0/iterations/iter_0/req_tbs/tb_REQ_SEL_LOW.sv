module tb_REQ_SEL_LOW;
  localparam SIZE = 8;
  reg [SIZE-1:0] in0, in1;
  reg sel;
  wire [SIZE-1:0] dout;
  integer i;

  dp_mux2es #(.SIZE(SIZE)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  task check(input [SIZE-1:0] a, input [SIZE-1:0] b);
    begin
      in0 = a; in1 = b; sel = 1'b0;
      #5;
      if (dout !== a)
        $fatal(1, "FAIL: [REQ_SEL_LOW] sel=0 in0=%h in1=%h dout=%h expected %h", a, b, dout, a);
    end
  endtask

  initial begin
    in0 = 0; in1 = 0; sel = 0;
    #5;
    // distinct data
    check(8'h00, 8'hFF);
    check(8'hFF, 8'h00);
    check(8'h55, 8'hAA);
    check(8'hAA, 8'h55);
    check(8'h12, 8'h34);
    for (i = 0; i < 200; i = i + 1) begin
      in0 = $urandom;
      in1 = $urandom;
      if (in1 == in0) in1 = ~in0;
      check(in0, in1);
    end
    // same data
    check(8'h00, 8'h00);
    check(8'hFF, 8'hFF);
    check(8'hA5, 8'hA5);
    for (i = 0; i < 50; i = i + 1) begin
      in0 = $urandom;
      check(in0, in0);
    end
    // in1 changes must not affect dout
    in0 = 8'h3C; in1 = 8'h00; sel = 0; #5;
    for (i = 0; i < 20; i = i + 1) begin
      in1 = $urandom; #5;
      if (dout !== 8'h3C)
        $fatal(1, "FAIL: [REQ_SEL_LOW] dout changed with in1 while sel=0");
    end
    // in0 changes must propagate
    for (i = 0; i < 20; i = i + 1) begin
      in0 = $urandom; #5;
      if (dout !== in0)
        $fatal(1, "FAIL: [REQ_SEL_LOW] dout did not follow in0 change");
    end
    // sel toggle back to 0
    in0 = 8'h11; in1 = 8'h22; sel = 1; #5;
    sel = 0; #5;
    if (dout !== 8'h11)
      $fatal(1, "FAIL: [REQ_SEL_LOW] dout wrong after sel 1->0");
    $display("PASS: [REQ_SEL_LOW]");
    $finish;
  end
endmodule
