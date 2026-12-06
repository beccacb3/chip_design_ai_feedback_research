module tb_REQ_DEST_REGISTER_WRITE;
  reg mclk = 0;
  reg puc;
  reg [3:0] alu_stat = 0, alu_stat_wr = 0;
  reg inst_bw = 0;
  reg [15:0] inst_dest = 0, inst_src = 0, pc = 16'h1234, reg_dest_val = 0, reg_sp_val = 0;
  reg reg_dest_wr = 0, reg_pc_call = 0, reg_sp_wr = 0, reg_sr_wr = 0, reg_sr_clr = 0, reg_incr = 0;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut (.cpuoff(cpuoff), .gie(gie), .oscoff(oscoff), .pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr), .reg_dest(reg_dest), .reg_src(reg_src), .scg1(scg1), .status(status),
    .alu_stat(alu_stat), .alu_stat_wr(alu_stat_wr), .inst_bw(inst_bw), .inst_dest(inst_dest),
    .inst_src(inst_src), .mclk(mclk), .pc(pc), .puc(puc), .reg_dest_val(reg_dest_val),
    .reg_dest_wr(reg_dest_wr), .reg_pc_call(reg_pc_call), .reg_sp_val(reg_sp_val),
    .reg_sp_wr(reg_sp_wr), .reg_sr_wr(reg_sr_wr), .reg_sr_clr(reg_sr_clr), .reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  reg [15:0] model [0:15];
  integer i, k;

  task check_reg(input integer r);
    begin
      inst_src = 16'h1 << r;
      inst_dest = 16'h1 << r;
      #1;
      if (reg_src !== model[r])
        $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] reg_src r%0d got %h exp %h", r, reg_src, model[r]);
      if (reg_dest !== model[r])
        $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] reg_dest r%0d got %h exp %h", r, reg_dest, model[r]);
    end
  endtask

  task check_all;
    integer j;
    begin
      for (j = 1; j < 16; j = j + 1)
        if (j != 2) check_reg(j);
    end
  endtask

  task wr(input integer r, input bw, input [15:0] v, input en);
    reg [15:0] e;
    begin
      @(negedge mclk);
      inst_dest = 16'h1 << r;
      inst_bw = bw;
      reg_dest_val = v;
      reg_dest_wr = en;
      @(negedge mclk);
      reg_dest_wr = 0;
      if (en) begin
        e = bw ? {8'h00, v[7:0]} : v;
        if (r == 1) e = e & 16'hFFFE;
        model[r] = e;
      end
      #1;
      check_all;
    end
  endtask

  initial begin
    puc = 1;
    @(negedge mclk); @(negedge mclk);
    puc = 0;
    for (i = 0; i < 16; i = i + 1) model[i] = 0;
    @(negedge mclk);
    check_all;
    for (i = 1; i < 16; i = i + 1) begin
      if (i != 2) begin
        wr(i, 0, 16'hA5C3 ^ (i * 16'h1111), 1);  // word write
        wr(i, 1, 16'hF2B7 ^ (i * 16'h0101), 1);  // byte write, nonzero upper byte
        wr(i, 0, 16'hFFFF, 1);
        wr(i, 1, 16'hFFFF, 1);
        wr(i, 0, 16'h5555, 1);
        wr(i, 0, 16'hFFFF, 0);                   // disabled write
        wr(i, 1, 16'hABCD, 0);
      end
    end
    // odd SP
    wr(1, 0, 16'h1235, 1);
    if (model[1] !== 16'h1234) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] model sp");
    wr(1, 1, 16'hFF81, 1);
    wr(1, 0, 16'h0001, 1);
    wr(1, 0, 16'hFFFF, 1);
    // re-write all to check isolation
    for (k = 15; k >= 1; k = k - 1)
      if (k != 2) wr(k, 0, 16'h1000 + k * 16'h0111, 1);
    $display("PASS: [REQ_DEST_REGISTER_WRITE]");
    $finish;
  end
endmodule
