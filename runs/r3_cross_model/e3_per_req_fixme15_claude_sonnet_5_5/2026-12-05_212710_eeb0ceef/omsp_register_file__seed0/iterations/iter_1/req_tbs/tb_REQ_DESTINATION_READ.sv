module tb_REQ_DESTINATION_READ;
  reg mclk = 0;
  reg puc;
  reg [3:0] alu_stat, alu_stat_wr;
  reg inst_bw;
  reg [15:0] inst_dest, inst_src, pc, reg_dest_val, reg_sp_val;
  reg reg_dest_wr, reg_pc_call, reg_sp_wr, reg_sr_wr, reg_sr_clr, reg_incr;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut(.cpuoff(cpuoff), .gie(gie), .oscoff(oscoff), .pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr), .reg_dest(reg_dest), .reg_src(reg_src), .scg1(scg1),
    .status(status), .alu_stat(alu_stat), .alu_stat_wr(alu_stat_wr), .inst_bw(inst_bw),
    .inst_dest(inst_dest), .inst_src(inst_src), .mclk(mclk), .pc(pc), .puc(puc),
    .reg_dest_val(reg_dest_val), .reg_dest_wr(reg_dest_wr), .reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val), .reg_sp_wr(reg_sp_wr), .reg_sr_wr(reg_sr_wr),
    .reg_sr_clr(reg_sr_clr), .reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  reg [15:0] exp [0:15];
  reg [15:0] msk [0:15];
  reg [15:0] pat [0:3];
  integer i, p;

  task wr(input integer n, input [15:0] v);
    begin
      @(negedge mclk);
      inst_dest = 16'h1 << n;
      reg_dest_val = v;
      reg_dest_wr = 1;
      @(negedge mclk);
      reg_dest_wr = 0;
      inst_dest = 0;
    end
  endtask

  task rd(input integer n);
    reg [15:0] g;
    begin
      inst_dest = 16'h1 << n;
      #1;
      g = reg_dest;
      if ((g & msk[n]) !== (exp[n] & msk[n]))
        $fatal(1, "FAIL: [REQ_DESTINATION_READ] r%0d read %h expected %h (mask %h)",
               n, g, exp[n], msk[n]);
    end
  endtask

  initial begin
    puc = 1; alu_stat = 0; alu_stat_wr = 0; inst_bw = 0; inst_dest = 0; inst_src = 0;
    pc = 16'h1234; reg_dest_val = 0; reg_dest_wr = 0; reg_pc_call = 0; reg_sp_val = 0;
    reg_sp_wr = 0; reg_sr_wr = 0; reg_sr_clr = 0; reg_incr = 0;
    pat[0] = 16'h5A5A; pat[1] = 16'hA5A4; pat[2] = 16'h0000; pat[3] = 16'hFFFF;
    for (i = 0; i < 16; i = i + 1) msk[i] = 16'hFFFF;
    msk[1] = 16'hFFFE;  // SP bit0 forced to 0
    msk[2] = 16'h00F8;  // SR: only control bits [7:3] compared
    msk[0] = 16'hFFFF;
    repeat (3) @(negedge mclk);
    puc = 0;
    @(negedge mclk);

    for (p = 0; p < 4; p = p + 1) begin
      for (i = 1; i < 16; i = i + 1) begin
        exp[i] = (pat[p] ^ (16'h1111 * i) ^ (i << 3)) & 16'hFFFF;
        wr(i, exp[i]);
      end
      // r0 follows pc
      pc = 16'h1234 + p; exp[0] = pc; rd(0);
      pc = 16'hBEEF; exp[0] = pc; rd(0);
      pc = 16'h0000; exp[0] = pc; rd(0);
      pc = 16'hFFFE; exp[0] = pc; rd(0);
      // all registers, with inst_src also varied
      for (i = 0; i < 16; i = i + 1) begin
        inst_src = 16'h8000 >> i;
        rd(i);
      end
      // pc change does not affect others
      pc = 16'h5555; exp[0] = pc;
      for (i = 15; i >= 0; i = i - 1) rd(i);
    end
    inst_dest = 0;
    $display("PASS: [REQ_DESTINATION_READ]");
    $finish;
  end
endmodule
