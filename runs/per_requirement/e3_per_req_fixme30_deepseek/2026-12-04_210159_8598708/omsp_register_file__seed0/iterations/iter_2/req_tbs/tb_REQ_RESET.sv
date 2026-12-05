module tb_REQ_RESET;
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
    
    // Task to check reset state (only checks registers and status bits)
    task check_reset_state;
        input string scenario;
        begin
            // Check all output control bits from status register
            if (cpuoff !== 0) $fatal(1, "FAIL: [REQ_RESET] %s - cpuoff not cleared", scenario);
            if (gie !== 0) $fatal(1, "FAIL: [REQ_RESET] %s - gie not cleared", scenario);
            if (oscoff !== 0) $fatal(1, "FAIL: [REQ_RESET] %s - oscoff not cleared", scenario);
            if (scg1 !== 0) $fatal(1, "FAIL: [REQ_RESET] %s - scg1 not cleared", scenario);
            if (status !== 4'h0) $fatal(1, "FAIL: [REQ_RESET] %s - status flags not cleared", scenario);
            
            // Check register outputs (only if selected)
            if (inst_dest !== 16'h0000) begin
                if (reg_dest !== 16'h0000) $fatal(1, "FAIL: [REQ_RESET] %s - reg_dest not zero", scenario);
            end
            if (inst_src !== 16'h0000) begin
                if (reg_src !== 16'h0000) $fatal(1, "FAIL: [REQ_RESET] %s - reg_src not zero", scenario);
            end
        end
    endtask
    
    // Task to write to a general-purpose register (not R2)
    task write_register;
        input [15:0] dest_sel;
        input [15:0] value;
        begin
            @(negedge mclk);
            inst_dest = dest_sel;
            reg_dest_val = value;
            reg_dest_wr = 1;
            @(posedge mclk);
            @(negedge mclk);
            reg_dest_wr = 0;
            inst_dest = 16'h0000;
            reg_dest_val = 16'h0000;
        end
    endtask
    
    // Task to write to status register via dedicated path
    task write_status;
        input [3:0] alu_flags;
        input [3:0] flag_wr;
        begin
            @(negedge mclk);
            alu_stat = alu_flags;
            alu_stat_wr = flag_wr;
            reg_sr_wr = 1;
            @(posedge mclk);
            @(negedge mclk);
            reg_sr_wr = 0;
            alu_stat = 4'h0;
            alu_stat_wr = 4'h0;
        end
    endtask
    
    // Task to apply reset
    task apply_reset;
        begin
            @(negedge mclk);
            puc = 1;
            @(posedge mclk);
            @(negedge mclk);
            puc = 0;
        end
    endtask
    
    // Task to read a register and check its value
    task check_register_value;
        input [15:0] dest_sel;
        input [15:0] expected;
        input string scenario;
        begin
            @(negedge mclk);
            inst_dest = dest_sel;
            @(posedge mclk);
            @(negedge mclk);
            if (reg_dest !== expected) 
                $fatal(1, "FAIL: [REQ_RESET] %s - register value mismatch, expected %04h, got %04h", 
                       scenario, expected, reg_dest);
            inst_dest = 16'h0000;
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize all inputs
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        inst_bw = 0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        pc = 16'h0000;
        puc = 0;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        
        // Wait for initial reset
        apply_reset();
        
        // Test 1: puc_asserted - basic reset check
        check_reset_state("puc_asserted");
        
        // Test 2: puc_with_dest_write - reset while writing to registers
        // First write some values to general-purpose registers
        write_register(16'h0002, 16'h1234);  // Write to R1
        write_register(16'h0008, 16'h9ABC);  // Write to R3
        write_register(16'h0010, 16'hDEF0);  // Write to R4
        
        // Verify writes took effect
        check_register_value(16'h0002, 16'h1234, "puc_with_dest_write pre-check R1");
        check_register_value(16'h0008, 16'h9ABC, "puc_with_dest_write pre-check R3");
        check_register_value(16'h0010, 16'hDEF0, "puc_with_dest_write pre-check R4");
        
        // Now apply reset while write is active
        @(negedge mclk);
        inst_dest = 16'h0002;
        reg_dest_val = 16'hFFFF;
        reg_dest_wr = 1;
        puc = 1;
        @(posedge mclk);
        @(negedge mclk);
        puc = 0;
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        reg_dest_val = 16'h0000;
        
        // Check reset state
        check_reset_state("puc_with_dest_write");
        
        // Test 3: puc_with_sr_write - reset while writing to status register
        // First set some status flags using dedicated status write path
        write_status(4'b1010, 4'b1111);  // Set all flags
        
        // Verify status was set
        @(negedge mclk);
        inst_dest = 16'h0004;  // R2 is status register
        @(posedge mclk);
        @(negedge mclk);
        if (status !== 4'b1010) $fatal(1, "FAIL: [REQ_RESET] puc_with_sr_write - pre-reset status check");
        inst_dest = 16'h0000;
        
        // Now apply reset while status write is active
        @(negedge mclk);
        alu_stat = 4'b0101;
        alu_stat_wr = 4'b1111;
        reg_sr_wr = 1;
        puc = 1;
        @(posedge mclk);
        @(negedge mclk);
        puc = 0;
        reg_sr_wr = 0;
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        
        // Check reset state
        check_reset_state("puc_with_sr_write");
        
        // Additional check: verify all registers are zero after reset
        // by reading each register (R1-R15, skipping R2 which is status)
        for (int i = 1; i <= 15; i++) begin
            if (i != 2) begin
                check_register_value(16'h0001 << i, 16'h0000, 
                                    $sformatf("register R%0d after reset", i));
            end
        end
        
        // Check status register is zero
        check_register_value(16'h0004, 16'h0000, "status register R2 after reset");
        
        // Final check of all outputs
        check_reset_state("final");
        
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
endmodule
