module tb_REQ_REGISTER_INCREMENT;

    // Parameters
    localparam NUM_REGS = 16;
    localparam BYTE_WIDTH = 1;
    localparam WORD_WIDTH = 2;

    // DUT signals
    logic [15:0] reg_dest_val;
    logic [15:0] reg_sp_val;
    logic [15:0] pc;
    logic [15:0] inst_dest;
    logic [15:0] inst_src;
    logic [3:0] alu_stat;
    logic [3:0] alu_stat_wr;
    logic inst_bw;
    logic reg_dest_wr;
    logic reg_sp_wr;
    logic reg_sr_wr;
    logic reg_sr_clr;
    logic reg_incr;
    logic puc;
    logic mclk;
    
    // DUT outputs
    logic cpuoff;
    logic gie;
    logic oscoff;
    logic [15:0] pc_sw;
    logic pc_sw_wr;
    logic [15:0] reg_dest;
    logic [15:0] reg_src;
    logic scg1;
    logic [3:0] status;

    // Register file instance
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
        .reg_pc_call(1'b0), // Not used in this test
        .reg_sp_val(reg_sp_val),
        .reg_sp_wr(reg_sp_wr),
        .reg_sr_wr(reg_sr_wr),
        .reg_sr_clr(reg_sr_clr),
        .reg_incr(reg_incr)
    );

    // Clock generation
    initial begin
        mclk = 0;
        forever #5 mclk = ~mclk; // 100MHz clock
    end

    // Test procedure
    initial begin
        // Initialize signals
        puc = 1;
        #10;
        puc = 0;

        // Test cases
        test_increment(1, 0, 0, 0, 0, 0, 0, 1); // byte_increment_r1
        test_increment(0, 1, 0, 0, 0, 0, 0, 1); // word_increment_r1
        test_increment(1, 0, 0, 0, 0, 0, 0, 3); // byte_increment_r3
        test_increment(0, 1, 0, 0, 0, 0, 0, 3); // word_increment_r3
        test_increment(1, 0, 0, 0, 0, 0, 0, 4); // byte_increment_r4
        test_increment(0, 1, 0, 0, 0, 0, 0, 4); // word_increment_r4
        test_increment(1, 0, 0, 0, 0, 0, 0, 5); // byte_increment_r5
        test_increment(0, 1, 0, 0, 0, 0, 0, 5); // word_increment_r5
        test_increment(1, 0, 0, 0, 0, 0, 0, 6); // byte_increment_r6
        test_increment(0, 1, 0, 0, 0, 0, 0, 6); // word_increment_r6
        test_increment(1, 0, 0, 0, 0, 0, 0, 7); // byte_increment_r7
        test_increment(0, 1, 0, 0, 0, 0, 0, 7); // word_increment_r7
        test_increment(1, 0, 0, 0, 0, 0, 0, 8); // byte_increment_r8
        test_increment(0, 1, 0, 0, 0, 0, 0, 8); // word_increment_r8
        test_increment(1, 0, 0, 0, 0, 0, 0, 9); // byte_increment_r9
        test_increment(0, 1, 0, 0, 0, 0, 0, 9); // word_increment_r9
        test_increment(1, 0, 0, 0, 0, 0, 0, 10); // byte_increment_r10
        test_increment(0, 1, 0, 0, 0, 0, 0, 10); // word_increment_r10
        test_increment(1, 0, 0, 0, 0, 0, 0, 11); // byte_increment_r11
        test_increment(0, 1, 0, 0, 0, 0, 0, 11); // word_increment_r11
        test_increment(1, 0, 0, 0, 0, 0, 0, 12); // byte_increment_r12
        test_increment(0, 1, 0, 0, 0, 0, 0, 12); // word_increment_r12
        test_increment(1, 0, 0, 0, 0, 0, 0, 13); // byte_increment_r13
        test_increment(0, 1, 0, 0, 0, 0, 0, 13); // word_increment_r13
        test_increment(1, 0, 0, 0, 0, 0, 0, 14); // byte_increment_r14
        test_increment(0, 1, 0, 0, 0, 0, 0, 14); // word_increment_r14
        test_increment(1, 0, 0, 0, 0, 0, 0, 15); // byte_increment_r15
        test_increment(0, 1, 0, 0, 0, 0, 0, 15); // word_increment_r15
        test_increment_wraparound(1); // byte_increment_wraparound
        test_increment_wraparound(0); // word_increment_wraparound
        test_increment_with_sr_clr(); // increment_with_sr_clr

        $display("PASS: [REQ_REGISTER_INCREMENT]");
        $finish;
    end

    // Task to perform increment tests
    task test_increment(logic byte_op, logic word_op, logic sr_clr, logic reg_dest_wr_val, logic reg_sp_wr_val, logic reg_sr_wr_val, logic reg_incr_val, int reg_num);
        begin
            // Setup
            reg_dest_val = 16'h0000; // Initialize destination register value
            reg_sp_val = 16'h0000; // Initialize stack pointer
            inst_bw = byte_op;
            inst_src = 16'h0001 << reg_num; // Select register
            reg_incr = 1;
            reg_dest_wr = reg_dest_wr_val;
            reg_sp_wr = reg_sp_wr_val;
            reg_sr_wr = reg_sr_wr_val;
            reg_sr_clr = sr_clr;
            #10; // Wait for clock edge

            // Check expected value
            if (byte_op) begin
                if (reg_num == 1) begin
                    if (reg_dest != 16'h0001) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] byte_increment_r1 failed");
                end else begin
                    if (reg_dest != (reg_num + 1)) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] byte_increment_r%d failed", reg_num);
                end
            end else begin
                if (reg_num == 1) begin
                    if (reg_dest != 16'h0002) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] word_increment_r1 failed");
                end else begin
                    if (reg_dest != (reg_num + 2)) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] word_increment_r%d failed", reg_num);
                end
            end
        end
    endtask

    // Task to perform wraparound tests
    task test_increment_wraparound(logic byte_op);
        begin
            reg_dest_val = 16'hFFFF; // Set to max value
            reg_sp_val = 16'h0000; // Initialize stack pointer
            inst_bw = byte_op;
            inst_src = 16'h0001; // Select r1
            reg_incr = 1;
            #10; // Wait for clock edge

            if (byte_op) begin
                if (reg_dest != 16'h00) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] byte_increment_wraparound failed");
            end else begin
                if (reg_dest != 16'h0000) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] word_increment_wraparound failed");
            end
        end
    endtask

    // Task to test increment with status register clear
    task test_increment_with_sr_clr();
        begin
            reg_dest_val = 16'h0000;
            reg_sp_val = 16'h0000; // Initialize stack pointer
            inst_bw = 1; // byte operation
            inst_src = 16'h0001; // Select r1
            reg_incr = 1;
            reg_sr_clr = 1; // Clear status register
            #10; // Wait for clock edge

            if (reg_dest != 16'h0001) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] increment_with_sr_clr failed");
        end
    endtask

endmodule
