module tb_REQ_RESET;
  reg mclk=0, puc=0, inst_bw=0, reg_dest_wr=0, reg_pc_call=0, reg_sp_wr=0, reg_sr_wr=0, reg_sr_clr=0, reg_incr=0;
  reg [3:0] alu_stat=0, alu_stat_wr=0;
  reg [15:0] inst_dest=0, inst_src=0, pc=16'h1234, reg_dest_val=0, reg_sp_val=0;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;
  integer i;

  omsp_register_file dut(.cpuoff(cpuoff), .gie(gie), .oscoff(oscoff), .pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr), .reg_dest(reg_dest), .reg_src(reg_src), .scg1(scg1), .status(status),
    .alu_stat(alu_stat), .alu_stat_wr(alu_stat_wr), .inst_bw(inst_bw), .inst_dest(inst_dest),
    .inst_src(inst_src), .mclk(mclk), .pc(pc), .puc(puc), .reg_dest_val(reg_dest_val),
    .reg_dest_wr(reg_dest_wr), .reg_pc_call(reg_pc_call), .reg_sp_val(reg_sp_val),
    .reg_sp_wr(reg_sp_wr), .reg_sr_wr(reg_sr_wr), .reg_sr_clr(reg_sr_clr), .reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  task clk; begin @(posedge mclk); #1; end endtask

  task idle; begin
    reg_dest_wr=0; reg_sp_wr=0; reg_sr_wr=0; reg_sr_clr=0; reg_incr=0;
    alu_stat_wr=0; inst_dest=0; inst_src=0; reg_pc_call=0;
  end endtask

  task fill; integer k; begin
    // write R3..R15 via dest
    for (k=3;k<16;k=k+1) begin
      inst_dest = 16'h1<<k; reg_dest_val = 16'hA5A5 ^ (k*16'h0101 + 16'h1111);
      reg_dest_wr=1; clk; reg_dest_wr=0;
    end
    reg_sp_val=16'h7FF1; reg_sp_wr=1; clk; reg_sp_wr=0;
    inst_dest=16'h0004; reg_dest_val=16'hFFFF; reg_dest_wr=1; reg_sr_wr=1; clk;
    idle;
  end endtask

  task check_zero(input [255:0] tag); integer k; begin
    idle;
    if (status!==4'h0) $fatal(1,"FAIL: [REQ_RESET] status not zero");
    if (cpuoff!==0 || gie!==0 || oscoff!==0 || scg1!==0) $fatal(1,"FAIL: [REQ_RESET] control bits not zero");
    for (k=1;k<16;k=k+1) begin
      inst_src = 16'h1<<k; inst_dest = 16'h1<<k; #1;
      if (reg_src!==16'h0) $fatal(1,"FAIL: [REQ_RESET] reg_src R%0d nonzero %h", k, reg_src);
      if (reg_dest!==16'h0) $fatal(1,"FAIL: [REQ_RESET] reg_dest R%0d nonzero", k);
    end
    idle;
  end endtask

  initial begin
    idle;
    puc=1; clk; clk; puc=0; clk;
    // verify fill actually works
    fill;
    inst_src=16'h0008; #1;
    if (reg_src===16'h0) $fatal(1,"FAIL: [REQ_RESET] setup write failed");
    idle;
    if (!(cpuoff&&gie&&oscoff&&scg1)) $fatal(1,"FAIL: [REQ_RESET] setup SR write failed");

    // scenario 1: puc asserted (async pulse between clocks, then clocked)
    #2 puc=1; #1; puc=0; #1;
    check_zero("a");

    // clocked puc
    fill; puc=1; clk; clk; puc=0; check_zero("b");

    // scenario 2: puc with dest write
    fill;
    inst_dest=16'h0100; reg_dest_val=16'hBEEF; reg_dest_wr=1;
    puc=1; clk; clk; puc=0; check_zero("c");
    for (i=3;i<16;i=i+1) begin
      fill;
      inst_dest=16'h1<<i; reg_dest_val=16'hFFFF; reg_dest_wr=1; reg_sp_val=16'h1111; reg_sp_wr=1;
      puc=1; clk; puc=0; check_zero("d");
    end

    // scenario 3: puc with SR write
    fill;
    inst_dest=16'h0004; reg_dest_val=16'hFFFF; reg_dest_wr=1; reg_sr_wr=1;
    alu_stat=4'hF; alu_stat_wr=4'hF;
    puc=1; clk; clk; puc=0; check_zero("e");
    // puc with alu status write only
    fill; alu_stat=4'hF; alu_stat_wr=4'hF;
    puc=1; clk; clk; puc=0; check_zero("f");

    // stays zero after release with no writes
    clk; clk; check_zero("g");

    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule
