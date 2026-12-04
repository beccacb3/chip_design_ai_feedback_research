module tb_REQ_DEST_REGISTER_WRITE;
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
    int test_count;

    // Task to reset DUT
    task reset_dut();
        puc = 1;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        inst_bw = 0;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        reg_pc_call = 0;
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        pc = 16'h0000;
        @(posedge mclk);
        #1;
        puc = 0;
        @(posedge mclk);
        #1;
    endtask

    // Task to write to a register
    task write_register(input [15:0] dest_sel, input [15:0] value, input bw);
        @(negedge mclk);
        inst_dest = dest_sel;
        reg_dest_val = value;
        reg_dest_wr = 1;
        inst_bw = bw;
        @(posedge mclk);
        #1;
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        inst_bw = 0;
    endtask

    // Task to read a register
    task read_register(input [15:0] src_sel, output [15:0] value);
        @(negedge mclk);
        inst_src = src_sel;
        @(posedge mclk);
        #1;
        value = reg_src;
        inst_src = 16'h0000;
    endtask

    // Task to check a register value
    task check_register(input [15:0] src_sel, input [15:0] expected, input string reg_name);
        logic [15:0] actual;
        read_register(src_sel, actual);
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] %s mismatch: expected %04h, got %04h", reg_name, expected, actual);
        end
    endtask

    // Task to test word write
    task test_word_write(input [15:0] dest_sel, input [15:0] value, input string reg_name);
        logic [15:0] expected;
        expected = value;
        // Mask bit 0 for stack pointer (r1)
        if (dest_sel == 16'h0002) begin
            expected = expected & 16'hFFFE;
        end
        write_register(dest_sel, value, 0);
        check_register(dest_sel, expected, reg_name);
        test_count++;
    endtask

    // Task to test byte write
    task test_byte_write(input [15:0] dest_sel, input [15:0] value, input string reg_name);
        logic [15:0] expected;
        expected = {8'h00, value[7:0]};
        // Mask bit 0 for stack pointer (r1)
        if (dest_sel == 16'h0002) begin
            expected = expected & 16'hFFFE;
        end
        write_register(dest_sel, value, 1);
        check_register(dest_sel, expected, reg_name);
        test_count++;
    endtask

    // Main test sequence
    initial begin
        test_count = 0;
        reset_dut();

        // Test word writes to all general-purpose registers (r1, r3-r15)
        // Note: r2 is the status register and is not tested via reg_dest_wr
        test_word_write(16'h0002, 16'h1234, "r1");
        test_word_write(16'h0008, 16'h9ABC, "r3");
        test_word_write(16'h0010, 16'hDEF0, "r4");
        test_word_write(16'h0020, 16'h1111, "r5");
        test_word_write(16'h0040, 16'h2222, "r6");
        test_word_write(16'h0080, 16'h3333, "r7");
        test_word_write(16'h0100, 16'h4444, "r8");
        test_word_write(16'h0200, 16'h5555, "r9");
        test_word_write(16'h0400, 16'h6666, "r10");
        test_word_write(16'h0800, 16'h7777, "r11");
        test_word_write(16'h1000, 16'h8888, "r12");
        test_word_write(16'h2000, 16'h9999, "r13");
        test_word_write(16'h4000, 16'hAAAA, "r14");
        test_word_write(16'h8000, 16'hBBBB, "r15");

        // Test byte writes to all general-purpose registers (r1, r3-r15)
        test_byte_write(16'h0002, 16'h12CD, "r1_byte");
        test_byte_write(16'h0008, 16'h5612, "r3_byte");
        test_byte_write(16'h0010, 16'h7834, "r4_byte");
        test_byte_write(16'h0020, 16'h9A56, "r5_byte");
        test_byte_write(16'h0040, 16'hBC78, "r6_byte");
        test_byte_write(16'h0080, 16'hDE9A, "r7_byte");
        test_byte_write(16'h0100, 16'hF0BC, "r8_byte");
        test_byte_write(16'h0200, 16'h11DE, "r9_byte");
        test_byte_write(16'h0400, 16'h22F0, "r10_byte");
        test_byte_write(16'h0800, 16'h3311, "r11_byte");
        test_byte_write(16'h1000, 16'h4422, "r12_byte");
        test_byte_write(16'h2000, 16'h5533, "r13_byte");
        test_byte_write(16'h4000, 16'h6644, "r14_byte");
        test_byte_write(16'h8000, 16'h7755, "r15_byte");

        // Test byte write with nonzero upper byte
        write_register(16'h0008, 16'hABCD, 1);
        check_register(16'h0008, 16'h00CD, "r3_nonzero_upper");
        test_count++;

        // Test odd stack pointer destination (bit 0 should be masked)
        write_register(16'h0002, 16'h1235, 0);
        check_register(16'h0002, 16'h1234, "r1_odd_sp");
        test_count++;

        // Test byte write to stack pointer with odd value
        write_register(16'h0002, 16'h12CD, 1);
        check_register(16'h0002, 16'h00CC, "r1_byte_odd_sp");
        test_count++;

        $display("PASS: [REQ_DEST_REGISTER_WRITE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] Test timeout");
    end

endmodule
