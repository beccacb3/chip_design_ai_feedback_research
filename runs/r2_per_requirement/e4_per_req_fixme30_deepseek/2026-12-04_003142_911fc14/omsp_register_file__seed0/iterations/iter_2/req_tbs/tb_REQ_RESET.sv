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
    initial mclk = 0;
    always #5 mclk = ~mclk;
    
    // Task to initialize all inputs
    task initialize_inputs();
        alu_stat = 4'b0000;
        alu_stat_wr = 4'b0000;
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
    endtask
    
    // Task to apply reset
    task apply_reset();
        puc = 1;
        @(negedge mclk);
        @(posedge mclk);
        #1;
        puc = 0;
    endtask
    
    // Task to check reset state
    task check_reset_state();
        // Check status register outputs
        if (status !== 4'b0000)
            $fatal(1, "FAIL: [REQ_RESET] status not cleared after reset, got %04b", status);
        if (cpuoff !== 0)
            $fatal(1, "FAIL: [REQ_RESET] cpuoff not cleared after reset");
        if (gie !== 0)
            $fatal(1, "FAIL: [REQ_RESET] gie not cleared after reset");
        if (oscoff !== 0)
            $fatal(1, "FAIL: [REQ_RESET] oscoff not cleared after reset");
        if (scg1 !== 0)
            $fatal(1, "FAIL: [REQ_RESET] scg1 not cleared after reset");
        
        // Check register file outputs
        for (int i = 1; i <= 15; i++) begin
            inst_src = 16'h0001 << i;
            inst_dest = 16'h0001 << i;
            #1;
            if (reg_src !== 16'h0000)
                $fatal(1, "FAIL: [REQ_RESET] register r%d not cleared after reset, got %04h", i, reg_src);
            if (reg_dest !== 16'h0000)
                $fatal(1, "FAIL: [REQ_RESET] register r%d not cleared after reset (dest), got %04h", i, reg_dest);
        end
        inst_src = 16'h0000;
        inst_dest = 16'h0000;
    endtask
    
    // Task to write a general-purpose register
    task write_register(input [3:0] reg_num, input [15:0] value);
        inst_dest = 16'h0001 << reg_num;
        reg_dest_val = value;
        reg_dest_wr = 1;
        @(negedge mclk);
        #1;
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        @(posedge mclk);
        #1;
    endtask
    
    // Task to write status register flags via ALU
    task write_status_flags(input [3:0] flags);
        alu_stat = flags;
        alu_stat_wr = 4'b1111;
        @(negedge mclk);
        #1;
        alu_stat_wr = 4'b0000;
        alu_stat = 4'b0000;
        @(posedge mclk);
        #1;
    endtask
    
    // Task to write status register control bits
    // Control bits are in bits [7:3] of r2: SCG1(7), OSCOFF(6), CPUOFF(5), GIE(4), N(3)
    task write_status_control(input [15:0] value);
        inst_dest = 16'h0004; // r2
        reg_dest_val = value;
        reg_dest_wr = 1;
        reg_sr_wr = 1;
        @(negedge mclk);
        #1;
        reg_dest_wr = 0;
        reg_sr_wr = 0;
        inst_dest = 16'h0000;
        @(posedge mclk);
        #1;
    endtask
    
    // Test 1: Basic reset
    initial begin
        // Initialize all inputs
        initialize_inputs();
        
        // Wait for initial stabilization
        @(posedge mclk);
        #1;
        
        // Test 1: puc_asserted
        $display("Test 1: puc_asserted");
        apply_reset();
        check_reset_state();
        
        // Test 2: puc_with_dest_write
        $display("Test 2: puc_with_dest_write");
        // First write some values to registers
        write_register(4'd1, 16'h1234);
        write_register(4'd2, 16'h5678);
        write_register(4'd3, 16'h9ABC);
        write_register(4'd15, 16'hDEF0);
        
        // Verify writes took effect
        inst_src = 16'h0002; // r1
        #1;
        if (reg_src !== 16'h1234)
            $fatal(1, "FAIL: [REQ_RESET] write to r1 failed before reset");
        inst_src = 16'h0000;
        
        // Now assert reset while dest write is active
        inst_dest = 16'h0002; // r1
        reg_dest_val = 16'hFFFF;
        reg_dest_wr = 1;
        puc = 1;
        @(negedge mclk);
        @(posedge mclk);
        #1;
        puc = 0;
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        
        // Check all registers are cleared
        check_reset_state();
        
        // Test 3: puc_with_sr_write
        $display("Test 3: puc_with_sr_write");
        // Write status flags via ALU
        write_status_flags(4'b1111);
        
        // Verify status flags were written
        if (status !== 4'b1111)
            $fatal(1, "FAIL: [REQ_RESET] status flags write failed before reset, got %04b", status);
        
        // Write control bits to status register
        // Set all control bits: SCG1(7), OSCOFF(6), CPUOFF(5), GIE(4)
        write_status_control(16'h00F0);
        
        // Verify control bits were written
        if (cpuoff !== 1)
            $fatal(1, "FAIL: [REQ_RESET] cpuoff not set before reset");
        if (gie !== 1)
            $fatal(1, "FAIL: [REQ_RESET] gie not set before reset");
        if (oscoff !== 1)
            $fatal(1, "FAIL: [REQ_RESET] oscoff not set before reset");
        if (scg1 !== 1)
            $fatal(1, "FAIL: [REQ_RESET] scg1 not set before reset");
        
        // Now assert reset while SR write is active
        inst_dest = 16'h0004; // r2
        reg_dest_val = 16'hFFFF;
        reg_dest_wr = 1;
        reg_sr_wr = 1;
        puc = 1;
        @(negedge mclk);
        @(posedge mclk);
        #1;
        puc = 0;
        reg_dest_wr = 0;
        reg_sr_wr = 0;
        inst_dest = 16'h0000;
        
        // Check all registers are cleared
        check_reset_state();
        
        // Also verify PC switch outputs are cleared
        if (pc_sw !== 16'h0000)
            $fatal(1, "FAIL: [REQ_RESET] pc_sw not cleared after reset");
        if (pc_sw_wr !== 0)
            $fatal(1, "FAIL: [REQ_RESET] pc_sw_wr not cleared after reset");
        
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Monitor for unexpected X states
    always @(posedge mclk) begin
        if (puc === 1'bx)
            $fatal(1, "FAIL: [REQ_RESET] puc signal is X");
    end
    
endmodule
