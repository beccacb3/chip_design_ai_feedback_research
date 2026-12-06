// Self-checking testbench for omsp_register_file
// Covers all requirement groups: REQ_RESET, REQ_DEST_REGISTER_WRITE,
// REQ_STACK_POINTER_WRITE, REQ_REGISTER_INCREMENT, REQ_STATUS_REGISTER_UPDATE,
// REQ_STATUS_OUTPUTS, REQ_SOURCE_READ, REQ_DESTINATION_READ, REQ_PC_SWITCH

`timescale 1ns / 1ps

module tb_omsp_register_file;

    // DUT signals
    logic               cpuoff;
    logic               gie;
    logic               oscoff;
    logic [15:0]        pc_sw;
    logic               pc_sw_wr;
    logic [15:0]        reg_dest;
    logic [15:0]        reg_src;
    logic               scg1;
    logic [3:0]         status;

    logic [3:0]         alu_stat;
    logic [3:0]         alu_stat_wr;
    logic               inst_bw;
    logic [15:0]        inst_dest;
    logic [15:0]        inst_src;
    logic               mclk;
    logic [15:0]        pc;
    logic               puc;
    logic [15:0]        reg_dest_val;
    logic               reg_dest_wr;
    logic               reg_pc_call;
    logic [15:0]        reg_sp_val;
    logic               reg_sp_wr;
    logic               reg_sr_wr;
    logic               reg_sr_clr;
    logic               reg_incr;

    // Expected register file model
    logic [15:0]        exp_r [0:15];  // r0 is always pc, r1..r15 are registers

    // Clock generation
    always #5 mclk = ~mclk;

    // DUT instantiation
    omsp_register_file dut (
        .cpuoff         (cpuoff),
        .gie            (gie),
        .oscoff         (oscoff),
        .pc_sw          (pc_sw),
        .pc_sw_wr       (pc_sw_wr),
        .reg_dest       (reg_dest),
        .reg_src        (reg_src),
        .scg1           (scg1),
        .status         (status),
        .alu_stat       (alu_stat),
        .alu_stat_wr    (alu_stat_wr),
        .inst_bw        (inst_bw),
        .inst_dest      (inst_dest),
        .inst_src       (inst_src),
        .mclk           (mclk),
        .pc             (pc),
        .puc            (puc),
        .reg_dest_val   (reg_dest_val),
        .reg_dest_wr    (reg_dest_wr),
        .reg_pc_call    (reg_pc_call),
        .reg_sp_val     (reg_sp_val),
        .reg_sp_wr      (reg_sp_wr),
        .reg_sr_wr      (reg_sr_wr),
        .reg_sr_clr     (reg_sr_clr),
        .reg_incr       (reg_incr)
    );

    // Helper functions
    function automatic logic [15:0] get_dest_val_in(input logic [15:0] val, input logic bw);
        if (bw)
            return {8'h00, val[7:0]};
        else
            return val;
    endfunction

    function automatic logic [15:0] get_incr_op(input logic bw);
        if (bw)
            return 16'd1;
        else
            return 16'd2;
    endfunction

    function automatic logic [15:0] get_incr_val(input logic [15:0] src_val, input logic bw);
        return src_val + get_incr_op(bw);
    endfunction

    // Task to apply reset and check
    task automatic apply_puc();
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        // After puc, all registers r1..r15 should be 0, r2 cleared
        // Update expected model
        for (int i = 1; i <= 15; i++) begin
            exp_r[i] = 16'h0000;
        end
        // Check outputs after reset
        @(negedge mclk);
        check_reset_values();
    endtask

    // Task to initialize all inputs to inactive
    task automatic init_inputs();
        alu_stat        <= 4'h0;
        alu_stat_wr     <= 4'h0;
        inst_bw         <= 1'b0;
        inst_dest       <= 16'h0000;
        inst_src        <= 16'h0000;
        pc              <= 16'h0000;
        puc             <= 1'b0;
        reg_dest_val    <= 16'h0000;
        reg_dest_wr     <= 1'b0;
        reg_pc_call     <= 1'b0;
        reg_sp_val      <= 16'h0000;
        reg_sp_wr       <= 1'b0;
        reg_sr_wr       <= 1'b0;
        reg_sr_clr      <= 1'b0;
        reg_incr        <= 1'b0;
    endtask

    // Task to wait one clock cycle and update expected state
    task automatic clock_cycle();
        @(posedge mclk);
        update_expected_state();
        @(negedge mclk);
    endtask

    // Update expected register file based on inputs at posedge
    task automatic update_expected_state();
        logic [15:0] dest_val_in;
        logic [15:0] incr_val;
        logic [15:0] incr_op;
        logic [15:0] inst_src_in;
        logic [15:0] r2_nxt;
        logic [3:0]  r2_flags;
        logic        r2_wr;
        logic [15:0] r2_val;

        // Determine inst_src_in
        if (reg_sr_clr)
            inst_src_in = 16'h0004;  // bit 2 set
        else
            inst_src_in = inst_src;

        // Determine dest_val_in
        dest_val_in = get_dest_val_in(reg_dest_val, inst_bw);

        // Determine incr_op and incr_val
        incr_op = get_incr_op(inst_bw);
        // reg_src is the current value of the selected source register
        // We need to compute it from expected model
        // For increment, we use the current expected value of the source register
        // But careful: reg_src is combinational, so it reflects current state
        // We'll compute incr_val based on expected model
        incr_val = 16'hxxxx; // placeholder, computed per register

        // Handle destination writes
        // r0 is special: always reflects pc, not written directly
        // r1 (SP) has special masking
        // r2 (SR) has special update logic
        // r3..r15 are general purpose

        // First, handle r2 (status register) update
        r2_wr = 1'b0;
        r2_val = exp_r[2];
        r2_flags = exp_r[2][3:0]; // V, N, Z, C? Actually spec says bits 8,2,1,0 for V,N,Z,C
        // Let's map: status[3:0] = {V, N, Z, C} from r2 bits 8,2,1,0
        // r2 bits: [15:9] reserved, [8] V, [7] SCG1, [6] reserved, [5] OSCOFF, [4] CPUOFF, [3] GIE, [2] N, [1] Z, [0] C
        // alu_stat[3:0] = {C, Z, N, V}? Spec says carry, zero, negative, overflow
        // Let's assume alu_stat[3:0] = {carry, zero, negative, overflow} = {C, Z, N, V}
        // alu_stat_wr[3:0] corresponds to same order

        if (reg_sr_clr) begin
            r2_val = 16'h0000;
        end else begin
            // Update flags based on alu_stat_wr
            for (int i = 0; i < 4; i++) begin
                if (alu_stat_wr[i]) begin
                    // Map alu_stat[i] to appropriate r2 bit
                    case (i)
                        0: r2_val[0] = alu_stat[0]; // C
                        1: r2_val[1] = alu_stat[1]; // Z
                        2: r2_val[2] = alu_stat[2]; // N
                        3: r2_val[8] = alu_stat[3]; // V
                    endcase
                end
            end

            // If r2 is being written via destination write
            if (inst_dest[2] && reg_dest_wr) begin
                r2_wr = 1'b1;
                // Upper bits [7:3] come from dest_val_in
                r2_val[7:3] = dest_val_in[7:3];
                // Flags: if alu_stat_wr not set, use dest_val_in bits
                // But spec says: "When reg_sr_clr is asserted, r2 is cleared to zero.
                // Otherwise, the status flags are updated from alu_stat when the
                // corresponding alu_stat_wr bits are set, or from the destination
                // value when r2_wr is asserted, or retain their previous values."
                // This implies alu_stat_wr takes priority over dest write for flags?
                // Actually: "The status register r2 is updated on each clock edge.
                // When reg_sr_clr is asserted, r2 is cleared to zero. Otherwise,
                // the status flags (carry, zero, negative, overflow) are updated
                // from alu_stat when the corresponding alu_stat_wr bits are set,
                // or from the destination value when r2_wr is asserted, or retain
                // their previous values."
                // This suggests: if alu_stat_wr bit is set, use alu_stat;
                // else if r2_wr, use dest_val_in; else retain.
                // We already applied alu_stat_wr above. Now for flags not written by alu,
                // if r2_wr, use dest_val_in bits.
                if (!alu_stat_wr[0]) r2_val[0] = dest_val_in[0];
                if (!alu_stat_wr[1]) r2_val[1] = dest_val_in[1];
                if (!alu_stat_wr[2]) r2_val[2] = dest_val_in[2];
                if (!alu_stat_wr[3]) r2_val[8] = dest_val_in[8];
            end
        end
        exp_r[2] = r2_val;

        // Handle r1 (SP) write
        if (inst_dest[1] && reg_dest_wr) begin
            // Destination write to r1
            exp_r[1] = {dest_val_in[15:1], 1'b0};
        end else if (reg_sp_wr) begin
            // SP write
            exp_r[1] = {reg_sp_val[15:1], 1'b0};
        end else if (reg_incr && inst_src_in[1]) begin
            // Increment r1
            incr_val = get_incr_val(exp_r[1], inst_bw);
            exp_r[1] = {incr_val[15:1], 1'b0};
        end

        // Handle r3..r15 writes and increments
        for (int i = 3; i <= 15; i++) begin
            if (inst_dest[i] && reg_dest_wr) begin
                exp_r[i] = dest_val_in;
            end else if (reg_incr && inst_src_in[i]) begin
                incr_val = get_incr_val(exp_r[i], inst_bw);
                exp_r[i] = incr_val;
            end
        end

        // r0 is always pc
        exp_r[0] = pc;
    endtask

    // Check reset values
    task automatic check_reset_values();
        // Check all registers via source reads
        for (int i = 1; i <= 15; i++) begin
            inst_src <= (1 << i);
            inst_dest <= 16'h0000;
            #1; // allow combinational propagation
            if (reg_src !== 16'h0000) begin
                $fatal(1, "[REQ_RESET] FAIL: Register r%0d not reset to zero, got %h", i, reg_src);
            end
        end
        // Check status outputs
        if (status !== 4'h0) $fatal(1, "[REQ_RESET] FAIL: status not zero after reset, got %b", status);
        if (cpuoff !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: cpuoff not zero after reset");
        if (gie !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: gie not zero after reset");
        if (oscoff !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: oscoff not zero after reset");
        if (scg1 !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: scg1 not zero after reset");
    endtask

    // Check source read
    task automatic check_source_read(input int reg_idx, input logic [15:0] expected_val);
        inst_src <= (1 << reg_idx);
        inst_dest <= 16'h0000;
        reg_sr_clr <= 1'b0;
        #1;
        if (reg_src !== expected_val) begin
            $fatal(1, "[REQ_SOURCE_READ] FAIL: reg_src for r%0d expected %h, got %h", reg_idx, expected_val, reg_src);
        end
    endtask

    // Check destination read
    task automatic check_dest_read(input int reg_idx, input logic [15:0] expected_val);
        inst_dest <= (1 << reg_idx);
        inst_src <= 16'h0000;
        #1;
        if (reg_dest !== expected_val) begin
            $fatal(1, "[REQ_DESTINATION_READ] FAIL: reg_dest for r%0d expected %h, got %h", reg_idx, expected_val, reg_dest);
        end
    endtask

    // Check status outputs
    task automatic check_status_outputs();
        logic expected_cpuoff, expected_gie, expected_oscoff, expected_scg1;
        logic [3:0] expected_status;

        // status bits: V (r2[8]), N (r2[2]), Z (r2[1]), C (r2[0])
        expected_status = {exp_r[2][8], exp_r[2][2], exp_r[2][1], exp_r[2][0]};
        expected_gie = exp_r[2][3];
        expected_cpuoff = exp_r[2][4];
        expected_oscoff = exp_r[2][5];
        expected_scg1 = exp_r[2][7];

        #1;
        if (status !== expected_status) begin
            $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: status expected %b, got %b", expected_status, status);
        end
        if (gie !== expected_gie) begin
            $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: gie expected %b, got %b", expected_gie, gie);
        end
        if (cpuoff !== expected_cpuoff) begin
            $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: cpuoff expected %b, got %b", expected_cpuoff, cpuoff);
        end
        if (oscoff !== expected_oscoff) begin
            $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: oscoff expected %b, got %b", expected_oscoff, oscoff);
        end
        if (scg1 !== expected_scg1) begin
            $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: scg1 expected %b, got %b", expected_scg1, scg1);
        end
    endtask

    // Check PC switch
    task automatic check_pc_switch(input logic expected_wr, input logic [15:0] expected_val);
        #1;
        if (pc_sw_wr !== expected_wr) begin
            $fatal(1, "[REQ_PC_SWITCH] FAIL: pc_sw_wr expected %b, got %b", expected_wr, pc_sw_wr);
        end
        if (expected_wr && pc_sw !== expected_val) begin
            $fatal(1, "[REQ_PC_SWITCH] FAIL: pc_sw expected %h, got %h", expected_val, pc_sw);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        mclk = 1'b0;
        init_inputs();
        puc = 1'b1;
        #10;
        puc = 1'b0;
        @(negedge mclk);

        // Initialize expected model
        for (int i = 0; i <= 15; i++) exp_r[i] = 16'h0000;
        exp_r[0] = pc; // r0 tracks pc

        // ============================================
        // [REQ_RESET] Test reset behavior
        // ============================================
        $display("Testing REQ_RESET...");
        // Already reset above, check values
        check_reset_values();

        // Test puc with dest write active
        inst_dest <= 16'h0008; // r3
        reg_dest_val <= 16'hABCD;
        reg_dest_wr <= 1'b1;
        inst_bw <= 1'b0;
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        @(negedge mclk);
        // Should be reset
        check_reset_values();
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;

        // Test puc with sr write active
        inst_dest <= 16'h0004; // r2
        reg_dest_val <= 16'hFFFF;
        reg_dest_wr <= 1'b1;
        reg_sr_wr <= 1'b1;
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        @(negedge mclk);
        check_reset_values();
        reg_dest_wr <= 1'b0;
        reg_sr_wr <= 1'b0;
        inst_dest <= 16'h0000;

        // ============================================
        // [REQ_DEST_REGISTER_WRITE] Test destination writes
        // ============================================
        $display("Testing REQ_DEST_REGISTER_WRITE...");

        // Test word write to r1 (SP) - bit 0 masked
        inst_dest <= 16'h0002; // r1
        reg_dest_val <= 16'hABCD;
        reg_dest_wr <= 1'b1;
        inst_bw <= 1'b0; // word
        clock_cycle();
        check_source_read(1, {16'hABCD[15:1], 1'b0});
        check_dest_read(1, {16'hABCD[15:1], 1'b0});
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;

        // Test byte write to r1
        inst_dest <= 16'h0002;
        reg_dest_val <= 16'hFFCD;
        reg_dest_wr <= 1'b1;
        inst_bw <= 1'b1; // byte
        clock_cycle();
        check_source_read(1, {8'h00, reg_dest_val[7:1], 1'b0});
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;

        // Test word write to r3
        inst_dest <= 16'h0008;
        reg_dest_val <= 16'h1234;
        reg_dest_wr <= 1'b1;
        inst_bw <= 1'b0;
        clock_cycle();
        check_source_read(3, 16'h1234);
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;

        // Test byte write to r3
        inst_dest <= 16'h0008;
        reg_dest_val <= 16'hAB56;
        reg_dest_wr <= 1'b1;
        inst_bw <= 1'b1;
        clock_cycle();
        check_source_read(3, {8'h00, 8'h56});
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;

        // Test writes to r4..r15 (word and byte)
        for (int i = 4; i <= 15; i++) begin
            // Word write
            inst_dest <= (1 << i);
            reg_dest_val <= 16'hA000 + i;
            reg_dest_wr <= 1'b1;
            inst_bw <= 1'b0;
            clock_cycle();
            check_source_read(i, 16'hA000 + i);
            reg_dest_wr <= 1'b0;
            inst_dest <= 16'h0000;

            // Byte write
            inst_dest <= (1 << i);
            reg_dest_val <= 16'hB0B0 + i;
            reg_dest_wr <= 1'b1;
            inst_bw <= 1'b1;
            clock_cycle();
            check_source_read(i, {8'h00, reg_dest_val[7:0]});
            reg_dest_wr <= 1'b0;
            inst_dest <= 16'h0000;
        end

        // Test byte write with non-zero upper byte
        inst_dest <= 16'h0008; // r3
        reg_dest_val <= 16'hFF77;
        reg_dest_wr <= 1'b1;
        inst_bw <= 1'b1;
        clock_cycle();
        check_source_read(3, {8'h00, 8'h77});
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;

        // Test odd stack pointer destination
        inst_dest <= 16'h0002; // r1
        reg_dest_val <= 16'hFFFF;
        reg_dest_wr <= 1'b1;
        inst_bw <= 1'b0;
        clock_cycle();
        check_source_read(1, 16'hFFFE);
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;

        // ============================================
        // [REQ_STACK_POINTER_WRITE] Test SP writes
        // ============================================
        $display("Testing REQ_STACK_POINTER_WRITE...");

        // SP write active
        reg_sp_val <= 16'h1234;
        reg_sp_wr <= 1'b1;
        clock_cycle();
        check_source_read(1, {16'h1234[15:1], 1'b0});
        reg_sp_wr <= 1'b0;

        // SP write odd value
        reg_sp_val <= 16'h5679;
        reg_sp_wr <= 1'b1;
        clock_cycle();
        check_source_read(1, 16'h5678);
        reg_sp_wr <= 1'b0;

        // SP write with increment (SP write should take priority)
        reg_sp_val <= 16'h2000;
        reg_sp_wr <= 1'b1;
        reg_incr <= 1'b1;
        inst_src <= 16'h0002; // r1
        inst_bw <= 1'b0;
        clock_cycle();
        check_source_read(1, 16'h2000); // SP write wins
        reg_sp_wr <= 1'b0;
        reg_incr <= 1'b0;
        inst_src <= 16'h0000;

        // Destination write priority over SP write
        inst_dest <= 16'h0002; // r1
        reg_dest_val <= 16'h3000;
        reg_dest_wr <= 1'b1;
        reg_sp_val <= 16'h4000;
        reg_sp_wr <= 1'b1;
        inst_bw <= 1'b0;
        clock_cycle();
        check_source_read(1, 16'h3000); // dest write wins
        reg_dest_wr <= 1'b0;
        reg_sp_wr <= 1'b0;
        inst_dest <= 16'h0000;

        // ============================================
        // [REQ_REGISTER_INCREMENT] Test increments
        // ============================================
        $display("Testing REQ_REGISTER_INCREMENT...");

        // Set initial values for increment tests
        for (int i = 1; i <= 15; i++) begin
            inst_dest <= (1 << i);
            reg_dest_val <= 16'h1000 + i;
            reg_dest_wr <= 1'b1;
            inst_bw <= 1'b0;
            clock_cycle();
        end
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;

        // Word increment r1
        inst_src <= 16'h0002;
        reg_incr <= 1'b1;
        inst_bw <= 1'b0;
        clock_cycle();
        check_source_read(1, {((16'h1001 + 2) & 16'hFFFE)}); // 0x1003 -> 0x1002 (bit0 masked)
        reg_incr <= 1'b0;
        inst_src <= 16'h0000;

        // Byte increment r1
        inst_src <= 16'h0002;
        reg_incr <= 1'b1;
        inst_bw <= 1'b1;
        clock_cycle();
        check_source_read(1, {((16'h1002 + 1) & 16'hFFFE)}); // 0x1003 -> 0x1002
        reg_incr <= 1'b0;
        inst_src <= 16'h0000;

        // Word increment r3..r15
        for (int i = 3; i <= 15; i++) begin
            inst_src <= (1 << i);
            reg_incr <= 1'b1;
            inst_bw <= 1'b0;
            clock_cycle();
            check_source_read(i, 16'h1000 + i + 2);
            reg_incr <= 1'b0;
            inst_src <= 16'h0000;
        end

        // Byte increment r3..r15
        for (int i = 3; i <= 15; i++) begin
            inst_src <= (1 << i);
            reg_incr <= 1'b1;
            inst_bw <= 1'b1;
            clock_cycle();
            check_source_read(i, 16'h1000 + i + 2 + 1);
            reg_incr <= 1'b0;
            inst_src <= 16'h0000;
        end

        // Word increment wraparound
        inst_dest <= 16'h0008; // r3
        reg_dest_val <= 16'hFFFE;
        reg_dest_wr <= 1'b1;
        inst_bw <= 1'b0;
        clock_cycle();
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;

        inst_src <= 16'h0008;
        reg_incr <= 1'b1;
        inst_bw <= 1'b0;
        clock_cycle();
        check_source_read(3, 16'h0000); // wraparound
        reg_incr <= 1'b0;
        inst_src <= 16'h0000;

        // Byte increment wraparound
        inst_dest <= 16'h0008;
        reg_dest_val <= 16'h00FF;
        reg_dest_wr <= 1'b1;
        inst_bw <= 1'b0;
        clock_cycle();
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;

        inst_src <= 16'h0008;
        reg_incr <= 1'b1;
        inst_bw <= 1'b1;
        clock_cycle();
        check_source_read(3, 16'h0100); // 0xFF + 1 = 0x100
        reg_incr <= 1'b0;
        inst_src <= 16'h0000;

        // Increment with sr_clr (inst_src_in becomes r2)
        // Set r2 to known value
        inst_dest <= 16'h0004; // r2
        reg_dest_val <= 16'h0050; // some value
        reg_dest_wr <= 1'b1;
        inst_bw <= 1'b0;
        clock_cycle();
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;

        reg_sr_clr <= 1'b1;
        reg_incr <= 1'b1;
        inst_src <= 16'h0008; // r3, but sr_clr forces r2
        inst_bw <= 1'b0;
        clock_cycle();
        // r2 should be incremented by 2: 0x0050 + 2 = 0x0052
        check_source_read(2, 16'h0052);
        reg_sr_clr <= 1'b0;
        reg_incr <= 1'b0;
        inst_src <= 16'h0000;

        // ============================================
        // [REQ_STATUS_REGISTER_UPDATE] Test SR updates
        // ============================================
        $display("Testing REQ_STATUS_REGISTER_UPDATE...");

        // SR clear active
        reg_sr_clr <= 1'b1;
        clock_cycle();
        check_source_read(2, 16'h0000);
        check_status_outputs();
        reg_sr_clr <= 1'b0;

        // SR write update
        inst_dest <= 16'h0004; // r2
        reg_dest_val <= 16'h00FF; // all flags set, upper bits 0x07 = 7'b0000_111? Actually 0x00FF = 0000_0000_1111_1111
        // bits: [8]=0, [7]=0, [6]=0, [5]=0, [4]=0, [3]=0, [2]=1, [1]=1, [0]=1
        reg_dest_wr <= 1'b1;
        inst_bw <= 1'b0;
        alu_stat_wr <= 4'h0;
        clock_cycle();
        check_source_read(2, 16'h00FF);
        check_status_outputs();
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;

        // SR retain flags (no write, no alu update)
        alu_stat_wr <= 4'h0;
        clock_cycle();
        check_source_read(2, 16'h00FF);
        check_status_outputs();

        // ALU flag writes
        // Test each flag individually
        // Flag 0 (C) write 0
        alu_stat <= 4'b0000; // C=0
        alu_stat_wr <= 4'b0001; // write C
        clock_cycle();
        if (exp_r[2][0] !== 1'b0) $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] FAIL: ALU flag 0 write 0 failed");
        check_status_outputs();

        // Flag 0 (C) write 1
        alu_stat <= 4'b0001; // C=1
        alu_stat_wr <= 4'b0001;
        clock_cycle();
        if (exp_r[2][0] !== 1'b1) $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] FAIL: ALU flag 0 write 1 failed");
        check_status_outputs();

        // Flag 1 (Z) write 0
        alu_stat <= 4'b0000; // Z=0
        alu_stat_wr <= 4'b0010;
        clock_cycle();
        if (exp_r[2][1] !== 1'b0) $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] FAIL: ALU flag 1 write 0 failed");
        check_status_outputs();

        // Flag 1 (Z) write 1
        alu_stat <= 4'b0010; // Z=1
        alu_stat_wr <= 4'b0010;
        clock_cycle();
        if (exp_r[2][1] !== 1'b1) $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] FAIL: ALU flag 1 write 1 failed");
        check_status_outputs();

        // Flag 2 (N) write 0
        alu_stat <= 4'b0000; // N=0
        alu_stat_wr <= 4'b0100;
        clock_cycle();
        if (exp_r[2][2] !== 1'b0) $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] FAIL: ALU flag 2 write 0 failed");
        check_status_outputs();

        // Flag 2 (N) write 1
        alu_stat <= 4'b0100; // N=1
        alu_stat_wr <= 4'b0100;
        clock_cycle();
        if (exp_r[2][2] !== 1'b1) $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] FAIL: ALU flag 2 write 1 failed");
        check_status_outputs();

        // Flag 3 (V) write 0
        alu_stat <= 4'b0000; // V=0
        alu_stat_wr <= 4'b1000;
        clock_cycle();
        if (exp_r[2][8] !== 1'b0) $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] FAIL: ALU flag 3 write 0 failed");
        check_status_outputs();

        // Flag 3 (V) write 1
        alu_stat <= 4'b1000; // V=1
        alu_stat_wr <= 4'b1000;
        clock_cycle();
        if (exp_r[2][8] !== 1'b1) $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] FAIL: ALU flag 3 write 1 failed");
        check_status_outputs();

        // ALU priority over SR write
        // Set up: dest write to r2 with value 0x0000, but alu writes C=1
        inst_dest <= 16'h0004;
        reg_dest_val <= 16'h0000;
        reg_dest_wr <= 1'b1;
        alu_stat <= 4'b0001; // C=1
        alu_stat_wr <= 4'b0001; // write C
        clock_cycle();
        // C should be 1 (from alu), other flags from dest (0)
        if (exp_r[2][0] !== 1'b1) $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] FAIL: ALU priority over SR write failed");
        if (exp_r[2][1] !== 1'b0) $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] FAIL: ALU priority over SR write failed for Z");
        if (exp_r[2][2] !== 1'b0) $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] FAIL: ALU priority over SR write failed for N");
        if (exp_r[2][8] !== 1'b0) $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] FAIL: ALU priority over SR write failed for V");
        check_status_outputs();
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;
        alu_stat_wr <= 4'h0;

        // ============================================
        // [REQ_STATUS_OUTPUTS] Test status outputs
        // ============================================
        $display("Testing REQ_STATUS_OUTPUTS...");

        // Set r2 to known pattern
        inst_dest <= 16'h0004;
        reg_dest_val <= 16'h0000; // all off
        reg_dest_wr <= 1'b1;
        clock_cycle();
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;
        check_status_outputs();

        // Test gie output set
        inst_dest <= 16'h0004;
        reg_dest_val <= 16'h0008; // GIE = bit 3
        reg_dest_wr <= 1'b1;
        clock_cycle();
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;
        if (gie !== 1'b1) $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: gie output set failed");
        check_status_outputs();

        // Test cpuoff output set
        inst_dest <= 16'h0004;
        reg_dest_val <= 16'h0010; // CPUOFF = bit 4
        reg_dest_wr <= 1'b1;
        clock_cycle();
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;
        if (cpuoff !== 1'b1) $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: cpuoff output set failed");
        check_status_outputs();

        // Test oscoff output set
        inst_dest <= 16'h0004;
        reg_dest_val <= 16'h0020; // OSCOFF = bit 5
        reg_dest_wr <= 1'b1;
        clock_cycle();
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;
        if (oscoff !== 1'b1) $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: oscoff output set failed");
        check_status_outputs();

        // Test scg1 output set
        inst_dest <= 16'h0004;
        reg_dest_val <= 16'h0080; // SCG1 = bit 7
        reg_dest_wr <= 1'b1;
        clock_cycle();
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;
        if (scg1 !== 1'b1) $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: scg1 output set failed");
        check_status_outputs();

        // Test all clear
        inst_dest <= 16'h0004;
        reg_dest_val <= 16'h0000;
        reg_dest_wr <= 1'b1;
        clock_cycle();
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;
        if (gie !== 1'b0) $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: gie output clear failed");
        if (cpuoff !== 1'b0) $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: cpuoff output clear failed");
        if (oscoff !== 1'b0) $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: oscoff output clear failed");
        if (scg1 !== 1'b0) $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: scg1 output clear failed");
        check_status_outputs();

        // Test cpuoff immediate write (combinational next value when r2_wr is active)
        // Spec says: "cpuoff output (bit 4 or combinational next value when r2_wr is active)"
        // This means cpuoff should reflect the new value immediately when r2 is being written
        inst_dest <= 16'h0004;
        reg_dest_val <= 16'h0010; // CPUOFF=1
        reg_dest_wr <= 1'b1;
        // Don't clock yet, check combinational output
        #1;
        if (cpuoff !== 1'b1) $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: cpuoff immediate write failed");
        clock_cycle();
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;
        check_status_outputs();

        // ============================================
        // [REQ_SOURCE_READ] Test source reads
        // ============================================
        $display("Testing REQ_SOURCE_READ...");

        // Set known values in all registers
        for (int i = 1; i <= 15; i++) begin
            inst_dest <= (1 << i);
            reg_dest_val <= 16'h2000 + i;
            reg_dest_wr <= 1'b1;
            inst_bw <= 1'b0;
            clock_cycle();
        end
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;

        // Read r0 (should be pc)
        pc <= 16'hABCD;
        #1;
        check_source_read(0, 16'hABCD);

        // Read r1..r15
        for (int i = 1; i <= 15; i++) begin
            check_source_read(i, exp_r[i]);
        end

        // Read with sr_clr (should force r2)
        reg_sr_clr <= 1'b1;
        inst_src <= 16'h0008; // r3, but sr_clr forces r2
        #1;
        if (reg_src !== exp_r[2]) begin
            $fatal(1, "[REQ_SOURCE_READ] FAIL: read with sr_clr expected r2 value %h, got %h", exp_r[2], reg_src);
        end
        reg_sr_clr <= 1'b0;
        inst_src <= 16'h0000;

        // ============================================
        // [REQ_DESTINATION_READ] Test destination reads
        // ============================================
        $display("Testing REQ_DESTINATION_READ...");

        // Read dest r0
        inst_dest <= 16'h0001;
        #1;
        if (reg_dest !== pc) $fatal(1, "[REQ_DESTINATION_READ] FAIL: reg_dest for r0 expected %h, got %h", pc, reg_dest);

        // Read dest r1..r15
        for (int i = 1; i <= 15; i++) begin
            check_dest_read(i, exp_r[i]);
        end

        // ============================================
        // [REQ_PC_SWITCH] Test PC switch
        // ============================================
        $display("Testing REQ_PC_SWITCH...");

        // PC write active (dest write to r0)
        inst_dest <= 16'h0001; // r0
        reg_dest_val <= 16'h3456;
        reg_dest_wr <= 1'b1;
        inst_bw <= 1'b0;
        #1;
        check_pc_switch(1'b1, 16'h3456);
        clock_cycle();
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;
        check_pc_switch(1'b0, 16'h0000);

        // PC call active
        reg_pc_call <= 1'b1;
        reg_dest_val <= 16'h789A;
        #1;
        check_pc_switch(1'b1, 16'h789A);
        clock_cycle();
        reg_pc_call <= 1'b0;
        check_pc_switch(1'b0, 16'h0000);

        // PC write byte mode
        inst_dest <= 16'h0001;
        reg_dest_val <= 16'hABCD;
        reg_dest_wr <= 1'b1;
        inst_bw <= 1'b1; // byte
        #1;
        check_pc_switch(1'b1, {8'h00, 8'hCD});
        clock_cycle();
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;

        // PC write word mode
        inst_dest <= 16'h0001;
        reg_dest_val <= 16'hEF01;
        reg_dest_wr <= 1'b1;
        inst_bw <= 1'b0; // word
        #1;
        check_pc_switch(1'b1, 16'hEF01);
        clock_cycle();
        reg_dest_wr <= 1'b0;
        inst_dest <= 16'h0000;

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
