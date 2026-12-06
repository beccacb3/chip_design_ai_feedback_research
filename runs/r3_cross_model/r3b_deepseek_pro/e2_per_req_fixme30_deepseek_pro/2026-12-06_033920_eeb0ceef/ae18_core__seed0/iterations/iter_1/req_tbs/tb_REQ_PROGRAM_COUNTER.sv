`timescale 1ns / 1ps

module tb_REQ_PROGRAM_COUNTER;
    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;

    wire wb_clk_o;
    wire wb_rst_o;
    wire [ISIZ-1:0] iwb_adr_o;
    wire [15:0] iwb_dat_o;
    wire iwb_stb_o;
    wire iwb_we_o;
    wire [1:0] iwb_sel_o;
    wire [DSIZ-1:0] dwb_adr_o;
    wire [7:0] dwb_dat_o;
    wire dwb_stb_o;
    wire dwb_we_o;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .clk_i(clk_i),
        .rst_i(rst_i),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .wb_clk_o(wb_clk_o),
        .wb_rst_o(wb_rst_o),
        .iwb_adr_o(iwb_adr_o),
        .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o),
        .iwb_we_o(iwb_we_o),
        .iwb_sel_o(iwb_sel_o),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o)
    );

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Instruction memory model
    logic [15:0] instr_mem [0:1023];
    logic instr_ack_pending;

    // Data memory model
    logic [7:0] data_mem [0:4095];
    logic data_ack_pending;

    // Expected PC tracking
    logic [20:0] expected_pc;

    // Test control
    integer test_phase;
    integer cycle_count;

    // Task to wait for specific number of clock cycles
    task automatic wait_clks(input int n);
        repeat(n) @(posedge clk_i);
    endtask

    // Task to apply reset
    task automatic apply_reset();
        rst_i <= 1'b1;
        int_i <= 2'b00;
        inte_i <= 2'b00;
        iwb_ack_i <= 1'b0;
        dwb_ack_i <= 1'b0;
        iwb_dat_i <= 16'h0000;
        dwb_dat_i <= 8'h00;
        instr_ack_pending <= 1'b0;
        data_ack_pending <= 1'b0;
        wait_clks(5);
        rst_i <= 1'b0;
        wait_clks(3);
    endtask

    // Task to load instruction into memory
    task automatic load_instr(input [19:0] addr, input [15:0] instr);
        instr_mem[addr[19:1]] = instr;
    endtask

    // Task to load data into memory
    task automatic load_data(input [11:0] addr, input [7:0] data);
        data_mem[addr] = data;
    endtask

    // Instruction memory response - registered ack with one cycle delay
    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;
            instr_ack_pending <= 1'b0;
        end else begin
            if (iwb_stb_o && !iwb_we_o && !instr_ack_pending) begin
                // Latch the read data and set pending ack
                iwb_dat_i <= instr_mem[iwb_adr_o[19:1]];
                instr_ack_pending <= 1'b1;
                iwb_ack_i <= 1'b0;
            end else if (iwb_stb_o && iwb_we_o && !instr_ack_pending) begin
                // Write operation
                instr_mem[iwb_adr_o[19:1]] <= iwb_dat_o;
                instr_ack_pending <= 1'b1;
                iwb_ack_i <= 1'b0;
            end else if (instr_ack_pending) begin
                // Assert ack one cycle after request
                iwb_ack_i <= 1'b1;
                instr_ack_pending <= 1'b0;
            end else begin
                iwb_ack_i <= 1'b0;
                instr_ack_pending <= 1'b0;
            end
        end
    end

    // Data memory response - registered ack with one cycle delay
    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            dwb_ack_i <= 1'b0;
            dwb_dat_i <= 8'h00;
            data_ack_pending <= 1'b0;
        end else begin
            if (dwb_stb_o && !dwb_we_o && !data_ack_pending) begin
                dwb_dat_i <= data_mem[dwb_adr_o];
                data_ack_pending <= 1'b1;
                dwb_ack_i <= 1'b0;
            end else if (dwb_stb_o && dwb_we_o && !data_ack_pending) begin
                data_mem[dwb_adr_o] <= dwb_dat_o;
                data_ack_pending <= 1'b1;
                dwb_ack_i <= 1'b0;
            end else if (data_ack_pending) begin
                dwb_ack_i <= 1'b1;
                data_ack_pending <= 1'b0;
            end else begin
                dwb_ack_i <= 1'b0;
                data_ack_pending <= 1'b0;
            end
        end
    end

    // Task to wait for and check an instruction fetch at expected address
    // Detects fetch when iwb_stb_o is asserted (address is valid at that time)
    task automatic check_pc_fetch(input [20:0] expected_addr, input string scenario);
        logic fetch_detected;
        integer timeout;
        fetch_detected = 1'b0;
        timeout = 0;

        // Wait for iwb_stb_o assertion (valid address on bus)
        while (!fetch_detected && timeout < 200) begin
            @(posedge clk_i);
            timeout = timeout + 1;
            if (iwb_stb_o && !iwb_we_o) begin
                fetch_detected = 1'b1;
                if (iwb_adr_o !== expected_addr[19:0]) begin
                    $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] %s - Expected PC=0x%05x, got 0x%05x",
                           scenario, expected_addr[19:0], iwb_adr_o);
                end
            end
        end

        if (!fetch_detected) begin
            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] %s - No instruction fetch detected within timeout (200 cycles)", scenario);
        end
    endtask

    // Task to wait for a fetch and return the address (for cases where we just need to advance)
    task automatic wait_fetch();
        integer timeout;
        timeout = 0;
        while (timeout < 200) begin
            @(posedge clk_i);
            timeout = timeout + 1;
            if (iwb_stb_o && !iwb_we_o) begin
                return;
            end
        end
        $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] wait_fetch - No instruction fetch detected within timeout");
    endtask

    // Initialize memory
    task automatic init_memory();
        integer i;
        for (i = 0; i < 1024; i++) begin
            instr_mem[i] = 16'h0000; // NOP
        end
        for (i = 0; i < 4096; i++) begin
            data_mem[i] = 8'h00;
        end
    endtask

    // Task to set up interrupt vectors
    task automatic setup_interrupt_vectors();
        load_instr(20'h00008, 16'h0000); // NOP at ISRL
        load_instr(20'h00018, 16'h0000); // NOP at ISRH
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk_i = 1'b0;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        instr_ack_pending = 1'b0;
        data_ack_pending = 1'b0;
        expected_pc = 21'h000000;
        test_phase = 0;
        cycle_count = 0;

        init_memory();
        setup_interrupt_vectors();

        // Apply reset
        apply_reset();
        expected_pc = 21'h000000;

        $display("=== Starting REQ_PROGRAM_COUNTER Tests ===");

        // Test 1: PC Reset
        test_pc_reset();

        // Test 2: PC Increment
        test_pc_increment();

        // Test 3: PC Near Branch
        test_pc_near_branch();

        // Test 4: PC Far Branch
        test_pc_far_branch();

        // Test 5: PC Return
        test_pc_return();

        // Test 6: PC ISR High
        test_pc_isrh();

        // Test 7: PC ISR Low
        test_pc_isrl();

        // Test 8: PC BCC (Branch on Condition)
        test_pc_bcc();

        // Test 9: PC Write PCL
        test_pc_write_pcl();

        $display("PASS: [REQ_PROGRAM_COUNTER]");
        $finish;
    end

    // Test PC Reset
    task automatic test_pc_reset();
        $display("  Test: PC Reset");
        // After reset, PC should be 0x00000
        // Load a NOP at reset vector so the core can fetch
        load_instr(20'h00000, 16'h0000); // NOP
        apply_reset();
        expected_pc = 21'h000000;
        check_pc_fetch(21'h000000, "pc_reset");
        expected_pc = 21'h000002;
        $display("    PC Reset: PASSED");
    endtask

    // Test PC Increment
    task automatic test_pc_increment();
        $display("  Test: PC Increment");
        // Load a sequence of NOPs to see PC increment
        // PC should increment by 2 for each instruction (16-bit instructions)
        load_instr(20'h00000, 16'h0000); // NOP
        load_instr(20'h00002, 16'h0000); // NOP
        load_instr(20'h00004, 16'h0000); // NOP
        load_instr(20'h00006, 16'h0000); // NOP

        apply_reset();
        expected_pc = 21'h000000;

        // Check first fetch at 0x00000
        check_pc_fetch(21'h000000, "pc_increment_fetch1");
        expected_pc = 21'h000002;

        // Check second fetch at 0x00002
        check_pc_fetch(21'h000002, "pc_increment_fetch2");
        expected_pc = 21'h000004;

        // Check third fetch at 0x00004
        check_pc_fetch(21'h000004, "pc_increment_fetch3");
        expected_pc = 21'h000006;

        $display("    PC Increment: PASSED");
    endtask

    // Test PC Near Branch
    task automatic test_pc_near_branch();
        $display("  Test: PC Near Branch");
        // BRA instruction: 1101 0nnn nnnn nnnn
        // PC = PC + 2 + 2*n (signed offset n)
        // BRA +4: offset = 2, so PC = 0x00000 + 2 + 4 = 0x00006
        load_instr(20'h00000, 16'hD002); // BRA +4
        load_instr(20'h00002, 16'h0000); // NOP (should be skipped)
        load_instr(20'h00004, 16'h0000); // NOP (should be skipped)
        load_instr(20'h00006, 16'h0000); // NOP (target)

        apply_reset();
        expected_pc = 21'h000000;

        // First fetch at 0x00000 (BRA)
        check_pc_fetch(21'h000000, "pc_near_branch_fetch1");
        expected_pc = 21'h000006;

        // Next fetch should be at 0x00006
        check_pc_fetch(21'h000006, "pc_near_branch_target");
        expected_pc = 21'h000008;

        $display("    PC Near Branch: PASSED");
    endtask

    // Test PC Far Branch
    task automatic test_pc_far_branch();
        $display("  Test: PC Far Branch");
        // GOTO instruction: 2-word instruction
        // First word: 1110 1111 k<7:0>
        // Second word: 1111 k<19:8>
        // PC<20:1> = k<19:0>
        // Target 0x10000 -> k = 0x08000
        // First word: 0xEF | 0x00 = 0xEF00
        // Second word: 0xF000 | 0x080 = 0xF080
        load_instr(20'h00000, 16'hEF00); // GOTO 0x10000 (first word)
        load_instr(20'h00002, 16'hF080); // GOTO 0x10000 (second word)
        load_instr(20'h10000, 16'h0000); // NOP at target

        apply_reset();
        expected_pc = 21'h000000;

        // First fetch at 0x00000 (GOTO first word)
        check_pc_fetch(21'h000000, "pc_far_branch_fetch1");
        // Second fetch at 0x00002 (GOTO second word)
        check_pc_fetch(21'h000002, "pc_far_branch_fetch2");
        expected_pc = 21'h10000;

        // Next fetch should be at 0x10000
        check_pc_fetch(21'h10000, "pc_far_branch_target");
        expected_pc = 21'h10002;

        $display("    PC Far Branch: PASSED");
    endtask

    // Test PC Return
    task automatic test_pc_return();
        $display("  Test: PC Return");
        // CALL 0x00100: k = 0x00080
        // First word: 0xEC | 0x80 = 0xEC80
        // Second word: 0xF000 | 0x000 = 0xF000
        // RETURN: 0x0002
        load_instr(20'h00000, 16'hEC80); // CALL 0x00100 (first word)
        load_instr(20'h00002, 16'hF000); // CALL 0x00100 (second word)
        load_instr(20'h00004, 16'h0000); // NOP (return target)
        load_instr(20'h00100, 16'h0002); // RETURN 0

        apply_reset();
        expected_pc = 21'h000000;

        // Fetch CALL first word
        check_pc_fetch(21'h000000, "pc_return_call1");
        // Fetch CALL second word
        check_pc_fetch(21'h000002, "pc_return_call2");
        expected_pc = 21'h00100;

        // Fetch at subroutine
        check_pc_fetch(21'h00100, "pc_return_subroutine");
        expected_pc = 21'h00004;

        // Fetch at return target
        check_pc_fetch(21'h00004, "pc_return_target");
        expected_pc = 21'h00006;

        $display("    PC Return: PASSED");
    endtask

    // Test PC ISR High
    task automatic test_pc_isrh();
        $display("  Test: PC ISR High");
        // ISR High vector is at 0x00018
        // int_i[1] is high priority, inte_i[7] enables high priority
        load_instr(20'h00000, 16'h0000); // NOP
        load_instr(20'h00002, 16'h0000); // NOP
        load_instr(20'h00004, 16'h0000); // NOP
        load_instr(20'h00018, 16'h0000); // NOP at ISRH

        apply_reset();
        expected_pc = 21'h000000;

        // Let the core fetch first instruction
        check_pc_fetch(21'h000000, "pc_isrh_before_int");
        expected_pc = 21'h000002;

        // Enable high-priority interrupt and trigger it
        @(negedge clk_i);
        inte_i[7] <= 1'b1;
        int_i[1] <= 1'b1;
        @(negedge clk_i);
        int_i[1] <= 1'b0;

        // The core should eventually fetch from 0x00018
        check_pc_fetch(21'h000018, "pc_isrh_vector");
        expected_pc = 21'h00001A;

        // Disable interrupt
        @(negedge clk_i);
        inte_i[7] <= 1'b0;

        $display("    PC ISR High: PASSED");
    endtask

    // Test PC ISR Low
    task automatic test_pc_isrl();
        $display("  Test: PC ISR Low");
        // ISR Low vector is at 0x00008
        // int_i[0] is low priority, inte_i[6] enables low priority
        load_instr(20'h00000, 16'h0000); // NOP
        load_instr(20'h00002, 16'h0000); // NOP
        load_instr(20'h00004, 16'h0000); // NOP
        load_instr(20'h00008, 16'h0000); // NOP at ISRL

        apply_reset();
        expected_pc = 21'h000000;

        // Let the core fetch first instruction
        check_pc_fetch(21'h000000, "pc_isrl_before_int");
        expected_pc = 21'h000002;

        // Enable low-priority interrupt and trigger it
        @(negedge clk_i);
        inte_i[6] <= 1'b1;
        int_i[0] <= 1'b1;
        @(negedge clk_i);
        int_i[0] <= 1'b0;

        // The core should eventually fetch from 0x00008
        check_pc_fetch(21'h000008, "pc_isrl_vector");
        expected_pc = 21'h00000A;

        // Disable interrupt
        @(negedge clk_i);
        inte_i[6] <= 1'b0;

        $display("    PC ISR Low: PASSED");
    endtask

    // Test PC BCC (Branch on Condition)
    task automatic test_pc_bcc();
        $display("  Test: PC BCC");
        // Test BZ (Branch if Zero) when Z=1
        // MOVLW 0x00: 0x0E00 (WREG = 0)
        // ADDLW 0x00: 0x0F00 (WREG = WREG + 0, sets Z)
        // BZ +4: 0xE002 (offset = 2, PC = PC + 2 + 4)
        load_instr(20'h00000, 16'h0E00); // MOVLW 0x00
        load_instr(20'h00002, 16'h0F00); // ADDLW 0x00
        load_instr(20'h00004, 16'hE002); // BZ +4
        load_instr(20'h00006, 16'h0000); // NOP (skipped)
        load_instr(20'h00008, 16'h0000); // NOP (skipped)
        load_instr(20'h0000A, 16'h0000); // NOP (target)

        apply_reset();
        expected_pc = 21'h000000;

        // Fetch MOVLW
        check_pc_fetch(21'h000000, "pc_bcc_movlw");
        expected_pc = 21'h000002;

        // Fetch ADDLW
        check_pc_fetch(21'h000002, "pc_bcc_addlw");
        expected_pc = 21'h000004;

        // Fetch BZ
        check_pc_fetch(21'h000004, "pc_bcc_bz");
        expected_pc = 21'h00000A;

        // Fetch at branch target
        check_pc_fetch(21'h00000A, "pc_bcc_target");
        expected_pc = 21'h00000C;

        // Test BNC (Branch if Not Carry) when C=0
        // MOVLW 0x00: 0x0E00 (doesn't affect C)
        // BNC +4: 0xE302 (branch if C=0)
        load_instr(20'h00000, 16'h0E00); // MOVLW 0x00
        load_instr(20'h00002, 16'hE302); // BNC +4
        load_instr(20'h00004, 16'h0000); // NOP (skipped)
        load_instr(20'h00006, 16'h0000); // NOP (skipped)
        load_instr(20'h00008, 16'h0000); // NOP (target)

        apply_reset();
        expected_pc = 21'h000000;

        // Fetch MOVLW
        check_pc_fetch(21'h000000, "pc_bcc_bnc_movlw");
        expected_pc = 21'h000002;

        // Fetch BNC
        check_pc_fetch(21'h000002, "pc_bcc_bnc");
        expected_pc = 21'h000008;

        // Fetch at target
        check_pc_fetch(21'h000008, "pc_bcc_bnc_target");
        expected_pc = 21'h00000A;

        $display("    PC BCC: PASSED");
    endtask

    // Test PC Write PCL
    task automatic test_pc_write_pcl();
        $display("  Test: PC Write PCL");
        // Writing to PCL (0xFFF9) updates PC<7:0>
        // PCLATH (0xFFFA) provides PC<15:8>
        // PCLATU (0xFFFB) provides PC<20:16>
        // Sequence:
        // MOVLB 0x0F: 0x010F (BSR = 15)
        // MOVLW 0x02: 0x0E02
        // MOVWF 0xFA: 0x6EFA (PCLATH = 0x02)
        // MOVLW 0x01: 0x0E01
        // MOVWF 0xFB: 0x6EFB (PCLATU = 0x01)
        // MOVLW 0x34: 0x0E34
        // MOVWF 0xF9: 0x6EF9 (PCL = 0x34, triggers jump)
        // Expected PC = {0x01, 0x02, 0x34} = 0x10234

        load_instr(20'h00000, 16'h010F); // MOVLB 0x0F
        load_instr(20'h00002, 16'h0E02); // MOVLW 0x02
        load_instr(20'h00004, 16'h6EFA); // MOVWF 0xFA (PCLATH)
        load_instr(20'h00006, 16'h0E01); // MOVLW 0x01
        load_instr(20'h00008, 16'h6EFB); // MOVWF 0xFB (PCLATU)
        load_instr(20'h0000A, 16'h0E34); // MOVLW 0x34
        load_instr(20'h0000C, 16'h6EF9); // MOVWF 0xF9 (PCL)
        load_instr(20'h10234, 16'h0000); // NOP at target

        apply_reset();
        expected_pc = 21'h000000;

        // Fetch MOVLB
        check_pc_fetch(21'h000000, "pc_write_pcl_movlb");
        expected_pc = 21'h000002;

        // Fetch MOVLW 0x02
        check_pc_fetch(21'h000002, "pc_write_pcl_movlw1");
        expected_pc = 21'h000004;

        // Fetch MOVWF PCLATH
        check_pc_fetch(21'h000004, "pc_write_pcl_movwf_pclath");
        expected_pc = 21'h000006;

        // Fetch MOVLW 0x01
        check_pc_fetch(21'h000006, "pc_write_pcl_movlw2");
        expected_pc = 21'h000008;

        // Fetch MOVWF PCLATU
        check_pc_fetch(21'h000008, "pc_write_pcl_movwf_pclatu");
        expected_pc = 21'h00000A;

        // Fetch MOVLW 0x34
        check_pc_fetch(21'h00000A, "pc_write_pcl_movlw3");
        expected_pc = 21'h00000C;

        // Fetch MOVWF PCL - this should cause a jump
        check_pc_fetch(21'h00000C, "pc_write_pcl_movwf_pcl");
        expected_pc = 21'h10234;

        // Fetch at target
        check_pc_fetch(21'h10234, "pc_write_pcl_target");
        expected_pc = 21'h10236;

        $display("    PC Write PCL: PASSED");
    endtask

    // Timeout watchdog
    initial begin
        #2000000;
        $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] Simulation timeout - tests did not complete");
    end

endmodule
