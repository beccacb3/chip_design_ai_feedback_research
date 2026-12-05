module tb_REQ_REGISTER_INCREMENT;
    // DUT signals
    logic        cpuoff, gie, oscoff, pc_sw_wr, scg1;
    logic [15:0] pc_sw, reg_dest, reg_src;
    logic [3:0]  status;
    logic [3:0]  alu_stat;
    logic [3:0]  alu_stat_wr;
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

    // Test control
    logic [15:0] reg_values [0:15];
    logic [15:0] src_sel;

    // Task to initialize DUT
    task reset_dut();
        puc = 1;
        alu_stat = 4'b0;
        alu_stat_wr = 4'b0;
        inst_bw = 0;
        inst_dest = 16'b0;
        inst_src = 16'b0;
        pc = 16'h0000;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        @(posedge mclk);
        #1;
        puc = 0;
        // Initialize all registers to known values
        for (int i = 0; i < 16; i++) begin
            reg_values[i] = 16'h0000;
        end
        // Set initial values for registers 1-15
        for (int i = 1; i < 16; i++) begin
            inst_dest = 16'b1 << i;
            reg_dest_val = 16'h1000 + i;
            reg_dest_wr = 1;
            @(posedge mclk);
            #1;
            reg_dest_wr = 0;
            // Apply R1 bit 0 masking for SP
            if (i == 1) begin
                reg_values[i] = (16'h1000 + i) & 16'hFFFE;
            end else begin
                reg_values[i] = 16'h1000 + i;
            end
            // Verify write
            inst_dest = 16'b1 << i;
            @(negedge mclk);
            #1;
            if (reg_dest !== reg_values[i]) begin
                $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] Register R%0d write verification failed. Expected: %04h, Got: %04h", i, reg_values[i], reg_dest);
            end
        end
        inst_dest = 16'b0;
        @(posedge mclk);
        #1;
    endtask

    // Task to perform increment test
    task test_increment(
        input integer reg_num,
        input logic bw,
        input logic use_sr_clr
    );
        logic [15:0] expected_val;
        logic [15:0] actual_val;
        integer incr_val;
        
        // Setup
        inst_bw = bw;
        reg_incr = 1;
        reg_sr_clr = use_sr_clr;
        
        if (use_sr_clr) begin
            // When reg_sr_clr is active, inst_src_in = 16'h0004 (R2)
            src_sel = 16'b1 << 2;
            inst_src = 16'b0; // Will be overridden
            expected_val = reg_values[2];
        end else begin
            src_sel = 16'b1 << reg_num;
            inst_src = src_sel;
            expected_val = reg_values[reg_num];
        end
        
        // Calculate expected increment
        incr_val = bw ? 1 : 2;
        expected_val = expected_val + incr_val;
        
        // Special handling for R1 (SP): mask bit 0 to zero
        if (reg_num == 1 && !use_sr_clr) begin
            expected_val[0] = 0;
        end
        
        // Apply stimulus at negedge
        @(negedge mclk);
        #1;
        
        // Wait for posedge to trigger DUT update
        @(posedge mclk);
        #1;
        
        // Sample output
        if (use_sr_clr) begin
            actual_val = reg_src;
            if (actual_val !== expected_val) begin
                $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] R2 increment with SR_CLR mismatch. Expected: %04h, Got: %04h", expected_val, actual_val);
            end
            reg_values[2] = expected_val;
        end else begin
            actual_val = reg_src;
            if (actual_val !== expected_val) begin
                $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] R%0d increment mismatch. Expected: %04h, Got: %04h", reg_num, expected_val, actual_val);
            end
            reg_values[reg_num] = expected_val;
        end
        
        // Clear stimulus
        reg_incr = 0;
        reg_sr_clr = 0;
        inst_src = 16'b0;
        @(posedge mclk);
        #1;
    endtask

    // Task to write a register value
    task write_register(
        input integer reg_num,
        input logic [15:0] value
    );
        logic [15:0] write_val;
        // Apply R1 bit 0 masking for SP
        if (reg_num == 1) begin
            write_val = value & 16'hFFFE;
        end else begin
            write_val = value;
        end
        inst_dest = 16'b1 << reg_num;
        reg_dest_val = write_val;
        reg_dest_wr = 1;
        @(posedge mclk);
        #1;
        reg_dest_wr = 0;
        reg_values[reg_num] = write_val;
        inst_dest = 16'b0;
        @(posedge mclk);
        #1;
    endtask

    // Main test sequence
    initial begin
        // Initialize
        reset_dut();
        
        // Test word increments for R1, R3-R15
        test_increment(1, 0, 0);  // word_increment_r1
        test_increment(3, 0, 0);  // word_increment_r3
        test_increment(4, 0, 0);  // word_increment_r4
        test_increment(5, 0, 0);  // word_increment_r5
        test_increment(6, 0, 0);  // word_increment_r6
        test_increment(7, 0, 0);  // word_increment_r7
        test_increment(8, 0, 0);  // word_increment_r8
        test_increment(9, 0, 0);  // word_increment_r9
        test_increment(10, 0, 0); // word_increment_r10
        test_increment(11, 0, 0); // word_increment_r11
        test_increment(12, 0, 0); // word_increment_r12
        test_increment(13, 0, 0); // word_increment_r13
        test_increment(14, 0, 0); // word_increment_r14
        test_increment(15, 0, 0); // word_increment_r15
        
        // Test byte increments for R1, R3-R15
        test_increment(1, 1, 0);  // byte_increment_r1
        test_increment(3, 1, 0);  // byte_increment_r3
        test_increment(4, 1, 0);  // byte_increment_r4
        test_increment(5, 1, 0);  // byte_increment_r5
        test_increment(6, 1, 0);  // byte_increment_r6
        test_increment(7, 1, 0);  // byte_increment_r7
        test_increment(8, 1, 0);  // byte_increment_r8
        test_increment(9, 1, 0);  // byte_increment_r9
        test_increment(10, 1, 0); // byte_increment_r10
        test_increment(11, 1, 0); // byte_increment_r11
        test_increment(12, 1, 0); // byte_increment_r12
        test_increment(13, 1, 0); // byte_increment_r13
        test_increment(14, 1, 0); // byte_increment_r14
        test_increment(15, 1, 0); // byte_increment_r15
        
        // Test wraparound
        // Set R3 to 0xFFFF for word wraparound
        write_register(3, 16'hFFFF);
        test_increment(3, 0, 0);  // word_increment_wraparound
        
        // Set R4 to 0x00FF for byte wraparound
        write_register(4, 16'h00FF);
        test_increment(4, 1, 0);  // byte_increment_wraparound
        
        // Test increment with SR clear
        // Set R2 to known value
        write_register(2, 16'h1234);
        test_increment(2, 0, 1);  // increment_with_sr_clr
        
        // All tests passed
        $display("PASS: [REQ_REGISTER_INCREMENT]");
        $finish;
    end

endmodule
