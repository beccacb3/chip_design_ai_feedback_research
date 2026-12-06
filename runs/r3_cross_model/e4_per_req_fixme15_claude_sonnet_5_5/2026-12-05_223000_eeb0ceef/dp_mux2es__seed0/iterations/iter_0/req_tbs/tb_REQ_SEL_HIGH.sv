module tb_REQ_SEL_HIGH;
  localparam SIZE = 8;
  reg  [SIZE-1:0] in0, in1;
  reg             sel;
  wire [SIZE-1:0] dout;

  dp_mux2es #(.SIZE(SIZE)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  task automatic check(input [SIZE-1:0] a, input [SIZE-1:0] b);
    begin
      in0 = a; in1 = b; sel = 1'b1;
      #1;
      if (dout !== b)
        $fatal(1, "FAIL: [REQ_SEL_HIGH] sel=1 in0=%h in1=%h dout=%h expected %h", a, b, dout, b);
    end
  endtask

  integer i;
  reg [SIZE-1:0] r0, r1;

  initial begin
    in0 = 0; in1 = 0; sel = 0;
    #1;
    // distinct data
    check(8'h00, 8'hFF);
    check(8'hFF, 8'h00);
    check(8'hAA, 8'h55);
    check(8'h55, 8'hAA);
    check(8'h01, 8'h80);
    check(8'h12, 8'h34);
    // same data
    check(8'h00, 8'h00);
    check(8'hFF, 8'hFF);
    check(8'hA5, 8'hA5);
    // in0 changes must not affect dout while sel=1
    in1 = 8'h3C; sel = 1; in0 = 8'h00; #1;
    for (i = 0; i < SIZE; i = i + 1) begin
      in0 = 8'h1 << i; #1;
      if (dout !== 8'h3C)
        $fatal(1, "FAIL: [REQ_SEL_HIGH] dout affected by in0 change, dout=%h", dout);
    end
    // transition sel 0 -> 1
    in0 = 8'h11; in1 = 8'hEE; sel = 0; #1;
    sel = 1; #1;
    if (dout !== 8'hEE)
      $fatal(1, "FAIL: [REQ_SEL_HIGH] after sel 0->1 dout=%h expected EE", dout);
    // random
    for (i = 0; i < 200; i = i + 1) begin
      r0 = $urandom; r1 = $urandom;
      if (i % 4 == 0) r1 = r0;
      check(r0, r1);
    end
    $display("PASS: [REQ_SEL_HIGH]");
    $finish;
  end
endmodule
