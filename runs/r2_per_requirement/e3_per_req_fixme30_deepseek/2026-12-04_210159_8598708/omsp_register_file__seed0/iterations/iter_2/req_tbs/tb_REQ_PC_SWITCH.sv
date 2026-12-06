module tb_REQ_PC_SWITCH;
    // DUT signals
    logic        cpuoff, gie, oscoff, scg1;
    logic [15:0] pc_sw;
    logic        pc_sw_wr;
    logic [15:0] reg_dest, reg_src;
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
    initial mclk = 0;
    always #5 mclk = ~mclk;
    
    // Task to apply reset
    task apply_reset();
        puc = 1;
        alu_stat = 4'b0;
        alu_stat_wr = 4'b0;
        inst_bw = 0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        pc = 16'h0000;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        @(negedge mclk);
        puc = 0;
        @(negedge mclk);
    endtask
    
    // Task to check pc_sw and pc_sw_wr
    task check_pc_switch(input [15:0] expected_pc_sw, input expected_pc_sw_wr, input string scenario);
        @(negedge mclk);
        if (pc_sw_wr !== expected_pc_sw_wr) begin
            $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr mismatch. Expected %0d, got %0d", scenario, expected_pc_sw_wr, pc_sw_wr);
        end
        if (pc_sw !== expected_pc_sw) begin
            $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw mismatch. Expected %0h, got %0h", scenario, expected_pc_sw, pc_sw);
        end
    endtask
    
    // Test 1: pc_write_active - Write to PC (r0) with reg_dest_wr
    initial begin
        apply_reset();
        
        // Scenario: pc_write_active
        // Write to PC (inst_dest bit 0 set) with reg_dest_wr
        inst_dest = 16'h0001; // r0
        reg_dest_val = 16'h1234;
        reg_dest_wr = 1;
        inst_bw = 0; // word mode
        @(negedge mclk);
        check_pc_switch(16'h1234, 1, "pc_write_active");
        
        // Reset for next test
        apply_reset();
        
        // Scenario: pc_call_active
        // reg_pc_call asserted
        reg_pc_call = 1;
        reg_dest_val = 16'hABCD;
        reg_dest_wr = 0; // no regular write
        @(negedge mclk);
        check_pc_switch(16'hABCD, 1, "pc_call_active");
        
        // Reset for next test
        apply_reset();
        
        // Scenario: pc_write_byte_mode
        // Write to PC in byte mode
        inst_dest = 16'h0001; // r0
        reg_dest_val = 16'h12FF;
        reg_dest_wr = 1;
        inst_bw = 1; // byte mode
        @(negedge mclk);
        check_pc_switch(16'h00FF, 1, "pc_write_byte_mode");
        
        // Reset for next test
        apply_reset();
        
        // Scenario: pc_write_word_mode
        // Write to PC in word mode
        inst_dest = 16'h0001; // r0
        reg_dest_val = 16'h5678;
        reg_dest_wr = 1;
        inst_bw = 0; // word mode
        @(negedge mclk);
        check_pc_switch(16'h5678, 1, "pc_write_word_mode");
        
        // Additional check: pc_sw_wr should be 0 when not writing to PC
        // but pc_sw still reflects the modified reg_dest_val_in
        apply_reset();
        inst_dest = 16'h0002; // r1
        reg_dest_val = 16'h1111;
        reg_dest_wr = 1;
        reg_pc_call = 0;
        inst_bw = 0; // word mode
        @(negedge mclk);
        check_pc_switch(16'h1111, 0, "no_pc_write");
        
        // Additional check: no_pc_write_byte_mode
        // pc_sw should reflect byte-mode zero-extension even without PC write
        apply_reset();
        inst_dest = 16'h0002; // r1
        reg_dest_val = 16'h12FF;
        reg_dest_wr = 1;
        reg_pc_call = 0;
        inst_bw = 1; // byte mode
        @(negedge mclk);
        check_pc_switch(16'h00FF, 0, "no_pc_write_byte_mode");
        
        // Additional check: pc_call_with_byte_mode
        // reg_pc_call with byte mode should still zero-extend
        apply_reset();
        reg_pc_call = 1;
        reg_dest_val = 16'h12FF;
        reg_dest_wr = 0;
        inst_bw = 1; // byte mode
        @(negedge mclk);
        check_pc_switch(16'h00FF, 1, "pc_call_byte_mode");
        
        $display("PASS: [REQ_PC_SWITCH]");
        $finish;
    end
    
endmodule
