module tb_REQ_DEST_REGISTER_WRITE;

    // Parameters
    localparam NUM_REGS = 16;
    localparam BYTE_WIDTH = 1;
    localparam WORD_WIDTH = 0;

    // DUT signals
    logic cpuoff, gie, oscoff, pc_sw_wr, reg_dest_wr, reg_sp_wr, reg_sr_wr, reg_sr_clr, reg_incr;
    logic [15:0] pc_sw, reg_dest, reg_src, pc, reg_dest_val, reg_sp_val, inst_dest, inst_src;
    logic [3:0] alu_stat, alu_stat_wr, status;
    logic inst_bw, puc, reg_pc_call;

    // DUT instance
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
    logic mclk;
    initial begin
        mclk = 0;
        forever #5 mclk = ~mclk; // 100MHz clock
    end

    // Test procedure
    initial begin
        // Reset DUT
        puc = 1;
        #10;
        puc = 0;

        // Test cases
        test_register_write(WORD_WIDTH, 16'h1234, 2'b00, 2'b00, 16'h0000); // word_write_r1
        test_register_write(BYTE_WIDTH, 16'h12FF, 2'b00, 2'b00, 16'h0000); // byte_write_r1
        test_register_write(WORD_WIDTH, 16'h5678, 2'b00, 2'b01, 16'h0000); // word_write_r3
        test_register_write(BYTE_WIDTH, 16'h56FF, 2'b00, 2'b01, 16'h0000); // byte_write_r3
        test_register_write(WORD_WIDTH, 16'h9ABC, 2'b00, 2'b10, 16'h0000); // word_write_r4
        test_register_write(BYTE_WIDTH, 16'h9AFF, 2'b00, 2'b10, 16'h0000); // byte_write_r4
        test_register_write(WORD_WIDTH, 16'hDEF0, 2'b00, 2'b11, 16'h0000); // word_write_r5
        test_register_write(BYTE_WIDTH, 16'hDEFF, 2'b00, 2'b11, 16'h0000); // byte_write_r5
        test_register_write(WORD_WIDTH, 16'h1357, 2'b00, 2'b100, 16'h0000); // word_write_r6
        test_register_write(BYTE_WIDTH, 16'h13FF, 2'b00, 2'b100, 16'h0000); // byte_write_r6
        test_register_write(WORD_WIDTH, 16'h2468, 2'b00, 2'b101, 16'h0000); // word_write_r7
        test_register_write(BYTE_WIDTH, 16'h24FF, 2'b00, 2'b101, 16'h0000); // byte_write_r7
        test_register_write(WORD_WIDTH, 16'h3579, 2'b00, 2'b110, 16'h0000); // word_write_r8
        test_register_write(BYTE_WIDTH, 16'h35FF, 2'b00, 2'b110, 16'h0000); // byte_write_r8
        test_register_write(WORD_WIDTH, 16'h468A, 2'b00, 2'b111, 16'h0000); // word_write_r9
        test_register_write(BYTE_WIDTH, 16'h46FF, 2'b00, 2'b111, 16'h0000); // byte_write_r9
        test_register_write(WORD_WIDTH, 16'h579B, 2'b00, 2'b1000, 16'h0000); // word_write_r10
        test_register_write(BYTE_WIDTH, 16'h57FF, 2'b00, 2'b1000, 16'h0000); // byte_write_r10
        test_register_write(WORD_WIDTH, 16'h68AC, 2'b00, 2'b1001, 16'h0000); // word_write_r11
        test_register_write(BYTE_WIDTH, 16'h68FF, 2'b00, 2'b1001, 16'h0000); // byte_write_r11
        test_register_write(WORD_WIDTH, 16'h79BD, 2'b00, 2'b1010, 16'h0000); // word_write_r12
        test_register_write(BYTE_WIDTH, 16'h79FF, 2'b00, 2'b1010, 16'h0000); // byte_write_r12
        test_register_write(WORD_WIDTH, 16'h8ACE, 2'b00, 2'b1011, 16'h0000); // word_write_r13
        test_register_write(BYTE_WIDTH, 16'h8AFF, 2'b00, 2'b1011, 16'h0000); // byte_write_r13
        test_register_write(WORD_WIDTH, 16'h9BDF, 2'b00, 2'b1100, 16'h0000); // word_write_r14
        test_register_write(BYTE_WIDTH, 16'h9BFF, 2'b00, 2'b1100, 16'h0000); // byte_write_r14
        test_register_write(WORD_WIDTH, 16'hACFE, 2'b00, 2'b1101, 16'h0000); // word_write_r15
        test_register_write(BYTE_WIDTH, 16'hACFF, 2'b00, 2'b1101, 16'h0000); // byte_write_r15
        test_register_write(BYTE_WIDTH, 16'hFF00, 2'b00, 2'b0000, 16'h0000); // byte_write_nonzero_upper_byte
        test_register_write(BYTE_WIDTH, 16'h0001, 2'b00, 2'b0001, 16'h0000); // odd_stack_pointer_destination

        $display("PASS: [REQ_DEST_REGISTER_WRITE]");
        $finish;
    end

    // Task to test register write
    task test_register_write(input logic width, input logic [15:0] value, input logic [1:0] reg_dest_idx, input logic [1:0] reg_src_idx, input logic [15:0] sp_value);
        begin
            // Prepare inputs
            inst_bw = width;
            reg_dest_val = value;
            reg_dest_wr = 1;
            reg_sp_val = sp_value;
            inst_dest = 16'b1 << reg_dest_idx; // One-hot encoding
            inst_src = 16'b1 << reg_src_idx; // One-hot encoding

            // Wait for clock edge
            @(posedge mclk);
            // Disable write
            reg_dest_wr = 0;

            // Check expected behavior
            if (reg_dest_idx == 2'b00) begin // r1 (stack pointer)
                if (width == BYTE_WIDTH) begin
                    if (reg_dest !== {8'b0, value[7:0]}) 
                        $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] byte_write_r1 failed");
                end else begin
                    if (reg_dest !== (value & 16'hFFFE)) // Mask bit 0
                        $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] word_write_r1 failed");
                end
            end else if (reg_dest_idx >= 2'b01 && reg_dest_idx <= 2'b1111) begin // r3 to r15
                if (width == BYTE_WIDTH) begin
                    if (reg_dest !== {8'b0, value[7:0]}) 
                        $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] byte_write_r" + reg_dest_idx + " failed");
                end else begin
                    if (reg_dest !== value) 
                        $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] word_write_r" + reg_dest_idx + " failed");
                end
            end else if (reg_dest_idx == 2'b10) begin // Non-zero upper byte
                if (reg_dest !== {8'b0, value[7:0]}) 
                    $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] byte_write_nonzero_upper_byte failed");
            end else if (reg_dest_idx == 2'b01) begin // Odd stack pointer destination
                if (reg_dest !== {8'b0, value[7:0]}) 
                    $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] odd_stack_pointer_destination failed");
            end
        end
    endtask

endmodule
