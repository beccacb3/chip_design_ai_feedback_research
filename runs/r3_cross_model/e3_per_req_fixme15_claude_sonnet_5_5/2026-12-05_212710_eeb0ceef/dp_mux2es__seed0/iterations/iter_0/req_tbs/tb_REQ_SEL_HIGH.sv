module tb_REQ_SEL_HIGH;
  localparam SIZE = 8;
  reg  [SIZE-1:0] in0, in1;
  reg             sel;
  wire [SIZE-1:0] dout;
  integer i;

  dp_mux2es #(.SIZE(SIZE)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  task check(input [SIZE-1:0] a, input [SIZE-1:0] b);
    begin
      in0 = a; in1 = b; sel = 1'b1;
      #5;
      if (dout !== b)
        $fatal(1, "FAIL: [REQ_SEL_HIGH] in0=%h in1=%h dout=%h expected %h", a, b, dout, b);
    end
  endtask

  initial begin
    in0 = 0; in1 = 0; sel = 0;
    #5;
    // sel_high_distinct_data
    check(8'h00, 8'hFF);
    check(8'hFF, 8'h00);
    check(8'hAA, 8'h55);
    check(8'h55, 8'hAA);
    check(8'h01, 8'h80);
    for (i = 0; i < 200; i = i + 1) begin
      in0 = $urandom; in1 = $urandom;
      if (in0 == in1) in1 = ~in1;
      check(in0, in1);
    end
    // sel_high_same_data
    check(8'h00, 8'h00);
    check(8'hFF, 8'hFF);
    check(8'hA5, 8'hA5);
    for (i = 0; i < 50; i = i + 1) begin
      in0 = $urandom;
      check(in0, in0);
    end
    // transition low->high
    for (i = 0; i < 50; i = i + 1) begin
      in0 = $urandom; in1 = ~in0; sel = 0; #5;
      if (dout !== in0)
        $fatal(1, "FAIL: [REQ_SEL_HIGH] sel=0 precondition dout=%h expected %h", dout, in0);
      sel = 1; #5;
      if (dout !== in1)
        $fatal(1, "FAIL: [REQ_SEL_HIGH] after sel rise dout=%h expected %h", dout, in1);
    end
    // change inputs while sel stays high
    sel = 1; in0 = 8'h12; in1 = 8'h34; #5;
    in0 = 8'h99; #5;
    if (dout !== 8'h34)
      $fatal(1, "FAIL: [REQ_SEL_HIGH] in0 change affected dout=%h", dout);
    in1 = 8'h77; #5;
    if (dout !== 8'h77)
      $fatal(1, "FAIL: [REQ_SEL_HIGH] dout did not follow in1, dout=%h", dout);
    $display("PASS: [REQ_SEL_HIGH]");
    $finish;
  end
endmodule
