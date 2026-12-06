module tb_REQ_STATUS_REGISTER_UPDATE;
  reg [3:0] alu_stat, alu_stat_wr;
  reg inst_bw, mclk, puc, reg_dest_wr, reg_pc_call, reg_sp_wr, reg_sr_wr, reg_sr_clr, reg_incr;
  reg [15:0] inst_dest, inst_src, pc, reg_dest_val, reg_sp_val;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut(.cpuoff(cpuoff),.gie(gie),.oscoff(oscoff),.pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr),.reg_dest(reg_dest),.reg_src(reg_src),.scg1(scg1),.status(status),
    .alu_stat(alu_stat),.alu_stat_wr(alu_stat_wr),.inst_bw(inst_bw),.inst_dest(inst_dest),
    .inst_src(inst_src),.mclk(mclk),.pc(pc),.puc(puc),.reg_dest_val(reg_dest_val),
    .reg_dest_wr(reg_dest_wr),.reg_pc_call(reg_pc_call),.reg_sp_val(reg_sp_val),
    .reg_sp_wr(reg_sp_wr),.reg_sr_wr(reg_sr_wr),.reg_sr_clr(reg_sr_clr),.reg_incr(reg_incr));

  initial mclk = 0;
  always #5 mclk = ~mclk;

  reg [15:0] m; // model of r2 (observable bits)

  task idle;
    begin
      alu_stat=0; alu_stat_wr=0; inst_bw=0; inst_dest=0; inst_src=0;
      reg_dest_val=0; reg_dest_wr=0; reg_pc_call=0; reg_sp_val=0; reg_sp_wr=0;
      reg_sr_wr=0; reg_sr_clr=0; reg_incr=0;
    end
  endtask

  task chk(input [127:0] name);
    begin
      if (status !== {m[8],m[2:0]}) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] status mismatch %0s got %b exp %b", name, status, {m[8],m[2:0]});
      if (cpuoff !== m[4] || gie !== m[3] || oscoff !== m[5] || scg1 !== m[7])
        $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] control bits mismatch %0s", name);
    end
  endtask

  // one cycle: apply, clock, update model, check
  task cyc(input [3:0] as, input [3:0] aw, input wr, input [15:0] val, input clr, input [127:0] name);
    reg [15:0] v; reg [15:0] n;
    begin
      @(negedge mclk);
      idle;
      alu_stat=as; alu_stat_wr=aw; reg_sr_wr=wr; reg_dest_val=val; reg_sr_clr=clr;
      v = val;
      n = m;
      if (clr) n = 0;
      else begin
        if (wr) begin n[7:3]=v[7:3]; end
        n[0] = aw[0] ? as[0] : wr ? v[0] : m[0];
        n[1] = aw[1] ? as[1] : wr ? v[1] : m[1];
        n[2] = aw[2] ? as[2] : wr ? v[2] : m[2];
        n[8] = aw[3] ? as[3] : wr ? v[8] : m[8];
      end
      @(posedge mclk); #1;
      m = n;
      chk(name);
    end
  endtask

  integer i, k;
  initial begin
    idle; puc = 1; m = 0;
    @(negedge mclk); @(negedge mclk);
    puc = 0;
    @(negedge mclk);
    // clear
    cyc(0,0,1,16'h01FF,0,"init write");
    cyc(0,0,0,0,1,"clear");
    // write update
    cyc(0,0,1,16'h01FF,0,"sr write all");
    cyc(0,0,1,16'h0000,0,"sr write zero");
    cyc(0,0,1,16'h00B8,0,"sr write upper");
    // retain
    cyc(4'hF,0,0,16'hFFFF,0,"retain");
    cyc(0,0,0,16'h0,0,"retain2");
    // clear with active writes
    cyc(4'hF,4'hF,1,16'hFFFF,1,"clear priority");
    // per-flag ALU writes with 0/1, with sr write of opposite value
    for (k=0;k<4;k=k+1) begin
      cyc(0,0,1,16'h01FF,0,"set all");
      cyc(0,4'b1<<k,0,0,0,"alu write 0");
      cyc(0,0,1,16'h0000,0,"clr all");
      cyc(4'b1<<k,4'b1<<k,0,0,0,"alu write 1");
      // priority over sr write
      cyc(0,4'b1<<k,1,16'h01FF,0,"alu prio 0");
      cyc(4'b1<<k,4'b1<<k,1,16'h0000,0,"alu prio 1");
    end
    // random
    for (i=0;i<200;i=i+1)
      cyc($random,$random,$random,$random,(($random&15)==0),"rand");
    $display("PASS: [REQ_STATUS_REGISTER_UPDATE]");
    $finish;
  end
endmodule
