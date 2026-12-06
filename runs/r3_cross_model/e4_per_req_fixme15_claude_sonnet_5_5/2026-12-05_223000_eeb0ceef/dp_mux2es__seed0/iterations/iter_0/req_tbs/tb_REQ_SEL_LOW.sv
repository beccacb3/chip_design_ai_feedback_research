module tb_REQ_SEL_LOW;
  localparam SIZE = 8;
  reg  [SIZE-1:0] in0, in1;
  reg             sel;
  wire [SIZE-1:0] dout;

  dp_mux2es #(.SIZE(SIZE)) dut (.dout(dout), .in0(in0), .in1(in1), .sel(sel));

  task automatic apply_check(input [SIZE-1:0] a, input [SIZE-1:0] b);
    begin
      in0 = a;
      in1 = b;
      sel = 1'b0;
      #1;
      if (dout !== a)
        $fatal(1, "FAIL: [REQ_SEL_LOW] sel=0 in0=%h in1=%h dout=%h expected %h", a, b, dout, a);
      // in1 must not influence output
      in1 = ~b;
      #1;
      if (dout !== a)
        $fatal(1, "FAIL: [REQ_SEL_LOW] dout changed with in1 while sel=0: dout=%h expected %h", dout, a);
    end
  endtask

  integer i;
  reg [SIZE-1:0] r;

  initial begin
    in0 = 0; in1 = 0; sel = 0;
    #1;
    // distinct data
    apply_check(8'h00, 8'hFF);
    apply_check(8'hFF, 8'h00);
    apply_check(8'hA5, 8'h5A);
    apply_check(8'h5A, 8'hA5);
    apply_check(8'h01, 8'h80);
    apply_check(8'h80, 8'h01);
    // same data
    apply_check(8'h00, 8'h00);
    apply_check(8'hFF, 8'hFF);
    apply_check(8'h3C, 8'h3C);
    // walking ones
    for (i = 0; i < SIZE; i = i + 1) begin
      r = 8'h01 << i;
      apply_check(r, ~r);
      apply_check(r, r);
    end
    // random
    for (i = 0; i < 200; i = i + 1) begin
      r = $urandom;
      apply_check(r, $urandom);
    end
    // same-data explicit with random
    for (i = 0; i < 20; i = i + 1) begin
      r = $urandom;
      in0 = r; in1 = r; sel = 0;
      #1;
      if (dout !== r)
        $fatal(1, "FAIL: [REQ_SEL_LOW] same data mismatch dout=%h expected %h", dout, r);
    end
    $display("PASS: [REQ_SEL_LOW]");
    $finish;
  end
endmodule
