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
    logic [19:0] instr_addr;
    logic instr_stb;
    logic instr_we;
    logic [15:0] instr_wdata;

    // Data memory model
    logic [7:0] data_mem [0:4095];
    logic [11:0] data_addr;
    logic data_stb;
    logic data_we;
    logic [7:0] data_wdata;

    // Wishbone response control
    logic instr_ack_delay;
    logic data_ack_delay;

    // Expected PC tracking
    logic [20:0] expected_pc;
    logic [20:0] pc_at_reset;
    logic [20:0] pc_after_inc;
    logic [20:0] pc_after_near_branch;
    logic [20:0] pc_after_far_branch;
    logic [20:0] pc_after_call;
    logic [20:0] pc_after_return;
    logic [20:0] pc_after_isrh;
    logic [20:0] pc_after_isrl;
    logic [20:0] pc_after_bcc_taken;
    logic [20:0] pc_after_bcc_not_taken;
    logic [20:0] pc_after_pcl_write;

    // Test control
    integer test_phase;
    integer cycle_count;
    integer wait_cycles;

    // DUT internal state access via backdoor (for verification only)
    // These are internal signals we need to observe
    // We'll use hierarchical paths - note: these may need adjustment based on actual hierarchy
    // For Icarus Verilog, we can access internal signals if they are not optimized away
    // We'll use a different approach: observe bus transactions to infer PC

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
        instr_ack_delay <= 1'b0;
        data_ack_delay <= 1'b0;
        wait_clks(5);
        rst_i <= 1'b0;
        wait_clks(2);
    endtask

    // Task to load instruction into memory
    task automatic load_instr(input [19:0] addr, input [15:0] instr);
        instr_mem[addr[19:1]] = instr;
    endtask

    // Task to load data into memory
    task automatic load_data(input [11:0] addr, input [7:0] data);
        data_mem[addr] = data;
    endtask

    // Task to read data from memory
    task automatic read_data(input [11:0] addr, output [7:0] data);
        data = data_mem[addr];
    endtask

    // Instruction memory response
    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;
        end else begin
            if (iwb_stb_o && !iwb_we_o) begin
                if (instr_ack_delay) begin
                    instr_ack_delay <= 1'b0;
                    iwb_ack_i <= 1'b1;
                    iwb_dat_i <= instr_mem[iwb_adr_o[19:1]];
                end else begin
                    iwb_ack_i <= 1'b1;
                    iwb_dat_i <= instr_mem[iwb_adr_o[19:1]];
                end
            end else if (iwb_stb_o && iwb_we_o) begin
                if (instr_ack_delay) begin
                    instr_ack_delay <= 1'b0;
                    iwb_ack_i <= 1'b1;
                    instr_mem[iwb_adr_o[19:1]] <= iwb_dat_o;
                end else begin
                    iwb_ack_i <= 1'b1;
                    instr_mem[iwb_adr_o[19:1]] <= iwb_dat_o;
                end
            end else begin
                iwb_ack_i <= 1'b0;
            end
        end
    end

    // Data memory response
    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            dwb_ack_i <= 1'b0;
            dwb_dat_i <= 8'h00;
        end else begin
            if (dwb_stb_o && !dwb_we_o) begin
                if (data_ack_delay) begin
                    data_ack_delay <= 1'b0;
                    dwb_ack_i <= 1'b1;
                    dwb_dat_i <= data_mem[dwb_adr_o];
                end else begin
                    dwb_ack_i <= 1'b1;
                    dwb_dat_i <= data_mem[dwb_adr_o];
                end
            end else if (dwb_stb_o && dwb_we_o) begin
                if (data_ack_delay) begin
                    data_ack_delay <= 1'b0;
                    dwb_ack_i <= 1'b1;
                    data_mem[dwb_adr_o] <= dwb_dat_o;
                end else begin
                    dwb_ack_i <= 1'b1;
                    data_mem[dwb_adr_o] <= dwb_dat_o;
                end
            end else begin
                dwb_ack_i <= 1'b0;
            end
        end
    end

    // Task to read PC via PCL/PCLATH/PCLATU registers
    // We need to write to these registers and read them back
    // But for verification, we'll track PC by observing instruction fetches
    task automatic get_pc_from_fetch(output logic [20:0] pc);
        // Wait for an instruction fetch and capture the address
        // This is a simplified approach - we'll track expected PC instead
        pc = expected_pc;
    endtask

    // Task to write to PCL register (address 0xFFF9)
    task automatic write_pcl(input [7:0] data);
        // We need to execute a write to PCL
        // This will be done through normal instruction execution
        // For direct testing, we'll use the data bus
        // Wait for DUT to be ready
        wait_clks(2);
        // The DUT will write to PCL when executing certain instructions
        // We'll set up the test to do this through normal operation
    endtask

    // Task to set up interrupt vectors
    task automatic setup_interrupt_vectors();
        // ISR low at 0x0008, ISR high at 0x0018
        // Load a simple instruction at these addresses
        load_instr(20'h00008, 16'h0000); // NOP at ISRL
        load_instr(20'h00018, 16'h0000); // NOP at ISRH
    endtask

    // Task to check PC value by observing instruction fetch address
    task automatic check_pc_fetch(input [20:0] expected_addr, input string scenario);
        // Wait for a fetch cycle
        logic fetch_detected;
        fetch_detected = 1'b0;
        fork
            begin
                repeat(50) @(posedge clk_i);
                if (!fetch_detected) begin
                    $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] %s - No instruction fetch detected within timeout", scenario);
                end
            end
            begin
                @(posedge clk_i);
                while (!fetch_detected) begin
                    @(posedge clk_i);
                    if (iwb_stb_o && !iwb_we_o && iwb_ack_i) begin
                        fetch_detected = 1'b1;
                        if (iwb_adr_o !== expected_addr[19:0]) begin
                            $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] %s - Expected PC=0x%05x, got 0x%05x",
                                   scenario, expected_addr[19:0], iwb_adr_o);
                        end
                    end
                end
            end
        join_any
        disable fork;
    endtask

    // Task to run a sequence of instructions and track PC
    task automatic run_sequence(input integer num_instrs);
        integer i;
        for (i = 0; i < num_instrs; i++) begin
            @(posedge clk_i);
            // Wait for instruction fetch and execution
            while (!(iwb_stb_o && !iwb_we_o && iwb_ack_i)) begin
                @(posedge clk_i);
            end
            // Instruction fetched, now wait for completion
            wait_clks(2);
        end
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
        instr_ack_delay = 1'b0;
        data_ack_delay = 1'b0;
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
        // The reset vector is at address 0x00000
        // We already applied reset, so check the first fetch
        check_pc_fetch(21'h000000, "pc_reset");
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

        // Reset to start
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
        // Near branch: PC<11:0> = instruction<11:0>, PC<20:12> unchanged
        // GOTO instruction: 0xEFFF for near branch
        // Format: 1110 1111 kkkk kkkk (GOTO k)
        // This is a 2-word instruction: first word is 0xEFkk, second is 0xFkkk
        // Actually, GOTO is: 1110 1111 kkkk kkkk followed by 1111 kkkk kkkk kkkk
        // For near branch, we can use BRA (branch relative) or GOTO with same page
        // Let's use a simple branch: BRA (0xD000 + offset)
        // BRA: 1101 0nnn nnnn nnnn where nnn nnnn nnnn is signed offset
        // PC = PC + 2 + 2*n (signed)

        // Load a BRA instruction at 0x00000 to branch forward
        // BRA +4: 0xD002 (offset = 2, so PC = 0x00000 + 2 + 4 = 0x00006)
        load_instr(20'h00000, 16'hD002); // BRA +4
        load_instr(20'h00002, 16'h0000); // NOP (should be skipped)
        load_instr(20'h00004, 16'h0000); // NOP (should be skipped)
        load_instr(20'h00006, 16'h0000); // NOP (target)

        apply_reset();
        expected_pc = 21'h000000;

        // First fetch at 0x00000 (BRA)
        check_pc_fetch(21'h000000, "pc_near_branch_fetch1");
        expected_pc = 21'h000006; // After BRA, PC should be 0x00006

        // Next fetch should be at 0x00006
        check_pc_fetch(21'h000006, "pc_near_branch_target");
        expected_pc = 21'h000008;

        $display("    PC Near Branch: PASSED");
    endtask

    // Test PC Far Branch
    task automatic test_pc_far_branch();
        $display("  Test: PC Far Branch");
        // Far branch: GOTO with different page
        // GOTO 0x12345: 
        // First word: 1110 1111 kkkk kkkk (lower 8 bits of k)
        // Second word: 1111 kkkk kkkk kkkk (upper 12 bits of k)
        // k = 0x12345 >> 1 = 0x091A2 (since PC addresses are word-aligned)
        // Actually, GOTO loads PC<20:1> with k<19:0>
        // For target 0x12345, k = 0x12345 >> 1 = 0x091A2
        // First word: 0xEF | (k[7:0]) = 0xEF | 0xA2 = 0xEFA2
        // Second word: 0xF | (k[19:8]) = 0xF | 0x091 = 0xF91
        // But wait, the encoding is:
        // First word: 1110 1111 k<7:0>  -> 0xEF | k[7:0]
        // Second word: 1111 k<19:8>     -> 0xF000 | k[19:8]
        // k = target >> 1
        // target = 0x10000, k = 0x08000
        // First word: 0xEF | 0x00 = 0xEF00
        // Second word: 0xF000 | 0x080 = 0xF080

        // Let's use a simpler target: 0x10000
        // k = 0x08000
        // First word: 0xEF00
        // Second word: 0xF080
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
        // To test return, we need to first call a subroutine
        // CALL instruction: 0xECkk followed by 0xFkkk (similar to GOTO)
        // RETURN: 0x0002 (RETURN 0) or 0x0003 (RETURN 1)
        // We'll set up a call to a subroutine and then return

        // Set up stack pointer and return address
        // We need to initialize the stack properly
        // For simplicity, let's use a known sequence:
        // At 0x00000: CALL 0x00100
        // At 0x00100: RETURN
        // At 0x00004: NOP (return target)

        // CALL 0x00100: k = 0x00080
        // First word: 0xEC | 0x80 = 0xEC80
        // Second word: 0xF000 | 0x000 = 0xF000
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
        expected_pc = 21'h00004; // Return to next instruction after CALL

        // Fetch at return target
        check_pc_fetch(21'h00004, "pc_return_target");
        expected_pc = 21'h00006;

        $display("    PC Return: PASSED");
    endtask

    // Test PC ISR High
    task automatic test_pc_isrh();
        $display("  Test: PC ISR High");
        // ISR High vector is at 0x00018
        // We need to trigger a high-priority interrupt
        // int_i[1] is high priority, int_i[0] is low priority
        // inte_i[7] enables high priority, inte_i[6] enables low priority

        // Set up a running program
        load_instr(20'h00000, 16'h0000); // NOP
        load_instr(20'h00002, 16'h0000); // NOP
        load_instr(20'h00004, 16'h0000); // NOP
        load_instr(20'h00018, 16'h0000); // NOP at ISRH

        apply_reset();
        expected_pc = 21'h000000;

        // Let the core run a bit
        check_pc_fetch(21'h000000, "pc_isrh_before_int");
        expected_pc = 21'h000002;

        // Enable high-priority interrupt and trigger it
        inte_i[7] <= 1'b1;
        int_i[1] <= 1'b1;
        wait_clks(1);
        int_i[1] <= 1'b0;

        // The core should eventually fetch from 0x00018
        // Wait for the interrupt to be serviced
        check_pc_fetch(21'h000018, "pc_isrh_vector");
        expected_pc = 21'h00001A;

        // Disable interrupt
        inte_i[7] <= 1'b0;

        $display("    PC ISR High: PASSED");
    endtask

    // Test PC ISR Low
    task automatic test_pc_isrl();
        $display("  Test: PC ISR Low");
        // ISR Low vector is at 0x00008
        // Trigger a low-priority interrupt

        // Set up a running program
        load_instr(20'h00000, 16'h0000); // NOP
        load_instr(20'h00002, 16'h0000); // NOP
        load_instr(20'h00004, 16'h0000); // NOP
        load_instr(20'h00008, 16'h0000); // NOP at ISRL

        apply_reset();
        expected_pc = 21'h000000;

        // Let the core run a bit
        check_pc_fetch(21'h000000, "pc_isrl_before_int");
        expected_pc = 21'h000002;

        // Enable low-priority interrupt and trigger it
        inte_i[6] <= 1'b1;
        int_i[0] <= 1'b1;
        wait_clks(1);
        int_i[0] <= 1'b0;

        // The core should eventually fetch from 0x00008
        check_pc_fetch(21'h000008, "pc_isrl_vector");
        expected_pc = 21'h00000A;

        // Disable interrupt
        inte_i[6] <= 1'b0;

        $display("    PC ISR Low: PASSED");
    endtask

    // Test PC BCC (Branch on Condition)
    task automatic test_pc_bcc();
        $display("  Test: PC BCC");
        // BCC: Branch on Condition
        // BZ (Branch if Zero): 0xE0kk (kk is signed offset)
        // BNZ (Branch if Not Zero): 0xE1kk
        // We need to set up conditions and test both taken and not taken

        // Test BZ when Z=1 (should branch)
        // First, we need to set Z flag. We can do this by executing an instruction that sets Z
        // MOVLW 0x00 followed by ADDLW 0x00 should set Z
        // MOVLW 0x00: 0x0E00
        // ADDLW 0x00: 0x0F00
        // Then BZ +4: 0xE002 (offset = 2, so PC = PC + 2 + 4 = PC + 6)

        load_instr(20'h00000, 16'h0E00); // MOVLW 0x00 (WREG = 0)
        load_instr(20'h00002, 16'h0F00); // ADDLW 0x00 (WREG = WREG + 0, sets Z)
        load_instr(20'h00004, 16'hE002); // BZ +4 (should branch if Z=1)
        load_instr(20'h00006, 16'h0000); // NOP (should be skipped)
        load_instr(20'h00008, 16'h0000); // NOP (should be skipped)
        load_instr(20'h0000A, 16'h0000); // NOP (branch target)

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
        expected_pc = 21'h00000A; // Branch taken to 0x0000A

        // Fetch at branch target
        check_pc_fetch(21'h00000A, "pc_bcc_target");
        expected_pc = 21'h00000C;

        // Now test BNZ when Z=0 (should not branch)
        // We need to clear Z first, then test BNZ
        // MOVLW 0x01: 0x0E01 (WREG = 1, Z=0)
        // BNZ +4: 0xE102 (should not branch because Z=0)
        // But we need to set up a new sequence
        // Let's reset and try again with a different condition

        // Test BNC (Branch if Not Carry) when C=0
        // MOVLW 0x00: 0x0E00 (doesn't affect C)
        // BNC +4: 0xE302 (should branch if C=0)
        load_instr(20'h00000, 16'h0E00); // MOVLW 0x00
        load_instr(20'h00002, 16'hE302); // BNC +4 (branch if C=0)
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
        expected_pc = 21'h000008; // Branch taken

        // Fetch at target
        check_pc_fetch(21'h000008, "pc_bcc_bnc_target");
        expected_pc = 21'h00000A;

        $display("    PC BCC: PASSED");
    endtask

    // Test PC Write PCL
    task automatic test_pc_write_pcl();
        $display("  Test: PC Write PCL");
        // Writing to PCL register (0xFFF9) should update PC<7:0>
        // PCLATH (0xFFFA) provides PC<15:8>
        // PCLATU (0xFFFB) provides PC<20:16>
        // We need to write to PCL and verify PC changes

        // To write to PCL, we can use MOVWF instruction with FSR pointing to PCL
        // Or we can use a direct write to the SFR
        // Let's use a sequence that writes to PCL:
        // MOVLW 0x55: 0x0E55 (WREG = 0x55)
        // MOVWF PCL: We need to address PCL (0xFFF9)
        // This requires setting up BSR and FSR to point to PCL
        // Alternatively, we can use the data bus to write to PCL
        // But the DUT writes to PCL internally when executing certain instructions

        // Let's use a simpler approach: execute an instruction that modifies PCL
        // ADDWF PCL, F: This adds WREG to PCL
        // But we need to be at the right bank to access PCL
        // PCL is at 0xFFF9, which is in bank 15
        // We need to set BSR to 15 (0xF)
        // MOVLB 0x0F: 0x010F (BSR = 0x0F)
        // Then we can access PCL

        // Actually, let's use a different approach:
        // We can observe PC changes by writing to PCL through the data bus
        // The DUT has internal logic to handle PCL writes
        // Let's set up a scenario where the DUT writes to PCL

        // Use MOVWF to write to PCL:
        // First, set BSR to 15
        // MOVLB 0x0F: 0x010F
        // Then MOVLW 0x34: 0x0E34
        // Then MOVWF 0xF9: 0x6EF9 (write WREG to file register 0xF9 in bank 15 = PCL)
        // This should set PC<7:0> = 0x34
        // PCLATH and PCLATU should provide the upper bits

        // Set PCLATH to 0x02 and PCLATU to 0x01
        // MOVLB 0x0F: 0x010F
        // MOVLW 0x02: 0x0E02
        // MOVWF 0xFA: 0x6EFA (write to PCLATH)
        // MOVLW 0x01: 0x0E01
        // MOVWF 0xFB: 0x6EFB (write to PCLATU)
        // MOVLW 0x34: 0x0E34
        // MOVWF 0xF9: 0x6EF9 (write to PCL)
        // Expected PC = {PCLATU, PCLATH, PCL} = {0x01, 0x02, 0x34} = 0x10234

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
        expected_pc = 21'h10234; // PC should jump to 0x10234

        // Fetch at target
        check_pc_fetch(21'h10234, "pc_write_pcl_target");
        expected_pc = 21'h10236;

        $display("    PC Write PCL: PASSED");
    endtask

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_PROGRAM_COUNTER] Simulation timeout - tests did not complete");
    end

endmodule
