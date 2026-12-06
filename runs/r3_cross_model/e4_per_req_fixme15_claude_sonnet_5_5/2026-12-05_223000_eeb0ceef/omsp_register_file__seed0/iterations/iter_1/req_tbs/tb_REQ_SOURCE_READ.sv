module tb_REQ_SOURCE_READ;
  reg mclk=0, puc=1, inst_bw=0, reg_dest_wr=0, reg_pc_call=0, reg_sp_wr=0, reg_sr_wr=0, reg_sr_clr=0, reg_incr=0;
  reg [3:0] alu_stat=0, alu_stat_wr=0;
  reg [15:0] inst_dest=0, inst_src=0, pc=0, reg_dest_val=0, reg_sp_val=0;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut(.cpuoff(cpuoff),.gie(gie),.oscoff(oscoff),.pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr),.reg_dest(reg_dest),.reg_src(reg_src),.scg1(scg1),.status(status),
    .alu_stat(alu_stat),.alu_stat_wr(alu_stat_wr),.inst_bw(inst_bw),.inst_dest(inst_dest),
    .inst_src(inst_src),.mclk(mclk),.pc(pc),.puc(puc),.reg_dest_val(reg_dest_val),
    .reg_dest_wr(reg_dest_wr),.reg_pc_call(reg_pc_call),.reg_sp_val(reg_sp_val),
    .reg_sp_wr(reg_sp_wr),.reg_sr_wr(reg_sr_wr),.reg_sr_clr(reg_sr_clr),.reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  reg [15:0] exp [0:15];
  integer i, k;
  reg [15:0] got, r2ref;

  task chk(input [15:0] e, input [15:0] g, input integer n);
    begin
      if (e !== g) $fatal(1, "FAIL: [REQ_SOURCE_READ] reg %0d exp %h got %h", n, e, g);
    end
  endtask

  task rd(input integer n);
    begin
      inst_src = 16'h1 << n;
      #1;
      got = reg_src;
    end
  endtask

  initial begin
    @(negedge mclk); @(negedge mclk);
    puc = 0;
    @(negedge mclk);

    // write r3..r15 via destination path
    for (i=3;i<16;i=i+1) begin
      inst_dest = 16'h1 << i;
      reg_dest_val = 16'h1111*(i%15+1) ^ (16'h0A05 + i);
      exp[i] = reg_dest_val;
      reg_dest_wr = 1;
      @(negedge mclk);
      reg_dest_wr = 0;
    end
    inst_dest = 0;

    // write r1 via SP path
    reg_sp_val = 16'hBEE0;
    reg_sp_wr = 1;
    @(negedge mclk);
    reg_sp_wr = 0;
    exp[1] = 16'hBEE0;

    // write r2 via dest path
    inst_dest = 16'h0004;
    reg_dest_val = 16'h0000;
    reg_dest_wr = 1;
    @(negedge mclk);
    reg_dest_wr = 0;
    inst_dest = 0;

    // read r0 follows pc
    for (k=0;k<4;k=k+1) begin
      pc = 16'h1234 + k*16'h1111;
      rd(0);
      chk(pc, got, 0);
    end

    // read r1, r3..r15 twice
    rd(1); chk(exp[1], got, 1);
    for (i=3;i<16;i=i+1) begin
      rd(i); chk(exp[i], got, i);
      rd(i); chk(exp[i], got, i);
    end

    // read r2 and capture reference
    rd(2);
    r2ref = got;
    rd(2);
    chk(r2ref, got, 2);

    // sr_clr forces r2 selection
    reg_sr_clr = 1;
    for (i=0;i<16;i=i+1) begin
      inst_src = 16'h1 << i;
      #1;
      chk(r2ref, reg_src, 100+i);
    end
    inst_src = 16'h0020;
    #1;
    chk(r2ref, reg_src, 105);
    reg_sr_clr = 0;
    #1;
    chk(exp[5], reg_src, 5);

    $display("PASS: [REQ_SOURCE_READ]");
    $finish;
  end
endmodule
