module tb_REQ_PC_SWITCH;
    // DUT signals
    logic        cpuoff;
    logic        gie;
    logic        oscoff;
    logic [15:0] pc_sw;
    logic        pc_sw_wr;
    logic [15:0] reg_dest;
    logic [15:0] reg_src;
    logic        scg1;
    logic  [3:0] status;
    
    logic  [3:0] alu_stat;
    logic  [3:0] alu_stat_wr;
    logic        inst_bw;
    logic [15:0] inst_dest;
    logic [15:0] inst_src;
    logic        mclk;
    logic [15:0] pc;
    logic        puc;
    logic [15:0] reg_dest_val;
    logic        reg_dest_wr;
    logic        reg_pc_call;
    logic [15:0] reg_sp_val;
    logic        reg_sp_wr;
    logic        reg_sr_wr;
    logic        reg_sr_clr;
    logic        reg_incr;
    
    // DUT instantiation
    omsp_register_file dut (
        .cpuoff(cpuoff),
        .gie(gie),
        .oscoff(oscoff),
        .pc_sw(pc_sw),
        .pc_sw_wr(pc_sw_wr),
        .reg_dest(reg_dest),
        .reg_src(reg_src),
        .scg1(scg1),
        .status(status),
        .alu_stat(alu_stat),
        .alu_stat_wr(alu_stat_wr),
        .inst_bw(inst_bw),
        .inst_dest(inst_dest),
        .inst_src(inst_src),
        .mclk(mclk),
        .pc(pc),
        .puc(puc),
        .reg_dest_val(reg_dest_val),
        .reg_dest_wr(reg_dest_wr),
        .reg_pc_call(reg_pc_call),
        .reg_sp_val(reg_sp_val),
        .reg_sp_wr(reg_sp_wr),
        .reg_sr_wr(reg_sr_wr),
        .reg_sr_clr(reg_sr_clr),
        .reg_incr(reg_incr)
    );
    
    // Clock generation
    initial begin
        mclk = 0;
        forever #5 mclk = ~mclk;
    end
    
    // Testbench control
    initial begin
        // Initialize all inputs
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        inst_bw = 0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        pc = 16'h0000;
        puc = 1;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        
        // Reset
        @(negedge mclk);
        puc = 0;
        @(negedge mclk);
        
        // Test 1: pc_write_active - Write to PC (r0) with reg_dest_wr
        @(negedge mclk);
        inst_dest = 16'h0001; // r0
        reg_dest_val = 16'h1234;
        reg_dest_wr = 1;
        inst_bw = 0; // word mode
        @(negedge mclk);
        if (pc_sw_wr !== 1) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr not asserted for PC write");
        if (pc_sw !== 16'h1234) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw incorrect for PC write, expected 0x1234, got 0x%04h", pc_sw);
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        
        // Test 2: pc_call_active - CALL instruction
        @(negedge mclk);
        reg_pc_call = 1;
        reg_dest_val = 16'h5678;
        @(negedge mclk);
        if (pc_sw_wr !== 1) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr not asserted for CALL");
        if (pc_sw !== 16'h5678) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw incorrect for CALL, expected 0x5678, got 0x%04h", pc_sw);
        @(negedge mclk);
        reg_pc_call = 0;
        
        // Test 3: pc_write_byte_mode - Byte write to PC
        @(negedge mclk);
        inst_dest = 16'h0001; // r0
        reg_dest_val = 16'h00AB;
        reg_dest_wr = 1;
        inst_bw = 1; // byte mode
        @(negedge mclk);
        if (pc_sw_wr !== 1) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr not asserted for byte PC write");
        if (pc_sw !== 16'h00AB) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw incorrect for byte PC write, expected 0x00AB, got 0x%04h", pc_sw);
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_bw = 0;
        inst_dest = 16'h0000;
        
        // Test 4: pc_write_word_mode - Word write to PC
        @(negedge mclk);
        inst_dest = 16'h0001; // r0
        reg_dest_val = 16'hABCD;
        reg_dest_wr = 1;
        inst_bw = 0; // word mode
        @(negedge mclk);
        if (pc_sw_wr !== 1) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr not asserted for word PC write");
        if (pc_sw !== 16'hABCD) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw incorrect for word PC write, expected 0xABCD, got 0x%04h", pc_sw);
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        
        // Test 5: No pc_sw_wr when writing to non-PC register
        @(negedge mclk);
        inst_dest = 16'h0002; // r1
        reg_dest_val = 16'h1111;
        reg_dest_wr = 1;
        @(negedge mclk);
        if (pc_sw_wr !== 0) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr asserted for non-PC write");
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        
        // Test 6: No pc_sw_wr when no write and no call
        @(negedge mclk);
        reg_dest_wr = 0;
        reg_pc_call = 0;
        @(negedge mclk);
        if (pc_sw_wr !== 0) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr asserted without write or call");
        
        // Test 7: pc_sw reflects reg_dest_val_in in byte mode with upper bits
        @(negedge mclk);
        inst_dest = 16'h0001; // r0
        reg_dest_val = 16'hFFAB;
        reg_dest_wr = 1;
        inst_bw = 1; // byte mode
        @(negedge mclk);
        if (pc_sw !== 16'h00AB) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw not zero-extended in byte mode, expected 0x00AB, got 0x%04h", pc_sw);
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_bw = 0;
        inst_dest = 16'h0000;
        
        // Test 8: pc_sw_wr with reg_pc_call even without reg_dest_wr
        @(negedge mclk);
        reg_pc_call = 1;
        reg_dest_wr = 0;
        reg_dest_val = 16'hDEAD;
        @(negedge mclk);
        if (pc_sw_wr !== 1) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr not asserted for CALL without reg_dest_wr");
        if (pc_sw !== 16'hDEAD) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw incorrect for CALL without reg_dest_wr, expected 0xDEAD, got 0x%04h", pc_sw);
        @(negedge mclk);
        reg_pc_call = 0;
        
        // Test 9: pc_sw_wr not asserted when reg_dest_wr=0 and reg_pc_call=0
        @(negedge mclk);
        reg_dest_wr = 0;
        reg_pc_call = 0;
        inst_dest = 16'h0001;
        @(negedge mclk);
        if (pc_sw_wr !== 0) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr asserted with no write enable and no call");
        
        // Test 10: pc_sw_wr not asserted when writing to PC but reg_dest_wr=0
        @(negedge mclk);
        inst_dest = 16'h0001;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        @(negedge mclk);
        if (pc_sw_wr !== 0) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr asserted for PC without write enable");
        
        $display("PASS: [REQ_PC_SWITCH]");
        $finish;
    end
    
endmodule
