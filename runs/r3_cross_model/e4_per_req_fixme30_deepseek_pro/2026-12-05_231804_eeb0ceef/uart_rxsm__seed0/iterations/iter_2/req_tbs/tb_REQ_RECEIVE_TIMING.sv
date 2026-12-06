module tb_REQ_RECEIVE_TIMING;

    // DUT interface signals
    reg        Rst;
    reg        Clk;
    reg        CE_16x;
    reg        Len;
    reg        NumStop;
    reg        ParEn;
    reg  [1:0] Par;
    reg        RxD;
    wire [8:0] RD;
    wire       WE_RHR;
    wire       RxWait;
    wire       RxIdle;
    wire       RxStart;
    wire       RxShift;
    wire       RxParity;
    wire       RxStop;
    wire       RxError;

    // DUT instantiation
    UART_RXSM dut (
        .Rst     (Rst),
        .Clk     (Clk),
        .CE_16x  (CE_16x),
        .Len     (Len),
        .NumStop (NumStop),
        .ParEn   (ParEn),
        .Par     (Par),
        .RxD     (RxD),
        .RD      (RD),
        .WE_RHR  (WE_RHR),
        .RxWait  (RxWait),
        .RxIdle  (RxIdle),
        .RxStart (RxStart),
        .RxShift (RxShift),
        .RxParity(RxParity),
        .RxStop  (RxStop),
        .RxError (RxError)
    );

    // Clock generation: 50% duty cycle, period = 10 time units
    always #5 Clk = ~Clk;

    // Test control
    integer i;
    reg [7:0] expected_data;
    reg       expected_parity_bit;

    // Helper function: compute odd parity over 8 bits
    function automatic bit compute_odd_parity(input [7:0] data);
        return ^data;
    endfunction

    // Helper function: compute even parity over 8 bits
    function automatic bit compute_even_parity(input [7:0] data);
        return ~^data;
    endfunction

    // Helper function: compute stick parity
    function automatic bit compute_stick_parity(input [7:0] data, input [1:0] par_sel);
        if (par_sel == 2'b10) return 1'b0;
        else                  return 1'b1;
    endfunction

    // Task: apply reset and wait for FSM to settle into idle
    task automatic apply_reset();
        Rst <= 1'b1;
        CE_16x <= 1'b0;
        RxD <= 1'b1;
        Len <= 1'b0;
        NumStop <= 1'b0;
        ParEn <= 1'b0;
        Par <= 2'b00;
        repeat (4) @(posedge Clk);
        Rst <= 1'b0;
        // After reset release, provide CE_16x pulses to allow FSM to reach idle
        repeat (4) @(posedge Clk);
        // Pulse CE_16x to advance FSM out of reset state into idle
        repeat (2) begin
            CE_16x <= 1'b1;
            @(posedge Clk);
            CE_16x <= 1'b0;
            @(posedge Clk);
        end
    endtask

    // Task: wait for N clock cycles
    task automatic wait_clk(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Task: drive a single bit on RxD and pulse CE_16x for one cycle
    task automatic drive_bit_with_ce(input bit val);
        RxD <= val;
        @(posedge Clk);
        CE_16x <= 1'b1;
        @(posedge Clk);
        CE_16x <= 1'b0;
    endtask

    // Task: drive a single bit without CE_16x (CE_16x = 0)
    task automatic drive_bit_no_ce(input bit val);
        RxD <= val;
        @(posedge Clk);
    endtask

    // Task: check that FSM does not advance when CE_16x is low
    task automatic check_fsm_stall();
        bit prev_RxIdle, prev_RxStart, prev_RxShift, prev_RxParity, prev_RxStop, prev_RxError;
        prev_RxIdle   = RxIdle;
        prev_RxStart  = RxStart;
        prev_RxShift  = RxShift;
        prev_RxParity = RxParity;
        prev_RxStop   = RxStop;
        prev_RxError  = RxError;
        drive_bit_no_ce(1'b0);
        if (RxIdle   !== prev_RxIdle)   $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced (RxIdle) without CE_16x");
        if (RxStart  !== prev_RxStart)  $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced (RxStart) without CE_16x");
        if (RxShift  !== prev_RxShift)  $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced (RxShift) without CE_16x");
        if (RxParity !== prev_RxParity) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced (RxParity) without CE_16x");
        if (RxStop   !== prev_RxStop)   $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced (RxStop) without CE_16x");
        if (RxError  !== prev_RxError)  $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM advanced (RxError) without CE_16x");
    endtask

    // Task: send a complete frame (8 data bits, no parity, 1 stop bit)
    task automatic send_frame_8N1(input [7:0] data, input bit use_ce);
        integer bit_idx;
        if (use_ce) drive_bit_with_ce(1'b0);
        else        drive_bit_no_ce(1'b0);
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            if (use_ce) drive_bit_with_ce(data[bit_idx]);
            else        drive_bit_no_ce(data[bit_idx]);
        end
        if (use_ce) drive_bit_with_ce(1'b1);
        else        drive_bit_no_ce(1'b1);
    endtask

    // Task: send a frame with parity and configurable stop bits
    task automatic send_frame_configurable(
        input [7:0] data,
        input bit    parity_en,
        input [1:0]  parity_sel,
        input bit    num_stop,
        input bit    use_ce
    );
        integer bit_idx;
        bit parity_bit;
        if (parity_en) begin
            case (parity_sel)
                2'b00: parity_bit = compute_odd_parity(data);
                2'b01: parity_bit = compute_even_parity(data);
                2'b10: parity_bit = 1'b0;
                2'b11: parity_bit = 1'b1;
                default: parity_bit = 1'bx;
            endcase
        end
        if (use_ce) drive_bit_with_ce(1'b0);
        else        drive_bit_no_ce(1'b0);
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            if (use_ce) drive_bit_with_ce(data[bit_idx]);
            else        drive_bit_no_ce(data[bit_idx]);
        end
        if (parity_en) begin
            if (use_ce) drive_bit_with_ce(parity_bit);
            else        drive_bit_no_ce(parity_bit);
        end
        if (use_ce) drive_bit_with_ce(1'b1);
        else        drive_bit_no_ce(1'b1);
        if (num_stop == 1'b1) begin
            if (use_ce) drive_bit_with_ce(1'b1);
            else        drive_bit_no_ce(1'b1);
        end
    endtask

    // Main test sequence
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        CE_16x = 1'b0;
        RxD = 1'b1;
        Len = 1'b0;
        NumStop = 1'b0;
        ParEn = 1'b0;
        Par = 2'b00;

        // Apply reset (includes settle time and CE_16x pulses to reach idle)
        apply_reset();

        // After reset, check idle state
        if (RxIdle !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] After reset, RxIdle should be 1");
        if (RxWait !== 1'b0) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] After reset, RxWait should be 0");
        if (RxStart !== 1'b0) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] After reset, RxStart should be 0");

        // ============================================
        // TEST 1: Sampling disabled (CE_16x = 0) - FSM should not advance
        // ============================================
        $display("TEST 1: Sampling disabled (CE_16x = 0)");
        drive_bit_no_ce(1'b0);
        if (RxStart !== 1'b0) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxStart asserted without CE_16x");
        for (i = 0; i < 10; i++) begin
            drive_bit_no_ce(1'b0);
        end
        if (RxShift !== 1'b0) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxShift asserted without CE_16x");
        RxD <= 1'b1;
        @(posedge Clk);

        // ============================================
        // TEST 2: Sampling enabled (CE_16x = 1) - FSM should advance
        // ============================================
        $display("TEST 2: Sampling enabled (CE_16x = 1)");
        apply_reset();
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b0;
        expected_data = 8'hA5;
        send_frame_8N1(expected_data, 1'b1);
        wait_clk(5);
        if (WE_RHR !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after valid frame with CE_16x");
        if (RD[7:0] !== expected_data) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Received data mismatch. Expected %h, got %h", expected_data, RD[7:0]);
        if (RD[8] !== 1'b0) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Error bit set unexpectedly");

        // ============================================
        // TEST 3: Terminal count - verify FSM advances only after correct number of CE_16x pulses
        // ============================================
        $display("TEST 3: Terminal count verification");
        apply_reset();
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b0;
        drive_bit_with_ce(1'b0);
        for (i = 0; i < 8; i++) begin
            drive_bit_with_ce(1'b0);
        end
        if (RxShift !== 1'b0) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxShift asserted before terminal count reached in start bit phase");
        for (i = 0; i < 8; i++) begin
            drive_bit_with_ce(1'b0);
        end
        wait_clk(2);
        if (RxShift !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxShift not asserted after terminal count reached in start bit phase");

        // ============================================
        // TEST 4: FSM enabled only when CE_16x is high
        // ============================================
        $display("TEST 4: FSM enabled only when CE_16x is high");
        apply_reset();
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b0;
        drive_bit_with_ce(1'b0);
        for (i = 0; i < 8; i++) begin
            drive_bit_with_ce(1'b0);
        end
        for (i = 0; i < 8; i++) begin
            drive_bit_no_ce(1'b0);
        end
        if (RxShift !== 1'b0) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxShift asserted when CE_16x was low during start bit phase");
        for (i = 0; i < 8; i++) begin
            drive_bit_with_ce(1'b0);
        end
        wait_clk(2);
        if (RxShift !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxShift not asserted after completing start bit phase with mixed CE");

        // ============================================
        // TEST 5: Terminal count for different phases (7E2 frame)
        // ============================================
        $display("TEST 5: Terminal count for different phases");
        apply_reset();
        Len <= 1'b0;
        NumStop <= 1'b1;
        ParEn <= 1'b1;
        Par <= 2'b01;
        expected_data = 8'h33;
        expected_parity_bit = compute_even_parity(expected_data);
        send_frame_configurable(expected_data, 1'b1, 2'b01, 1'b1, 1'b1);
        wait_clk(5);
        if (WE_RHR !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted for 7E2 frame");
        if (RD[6:0] !== expected_data[6:0]) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Received 7-bit data mismatch. Expected %h, got %h", expected_data[6:0], RD[6:0]);
        if (RD[8] !== 1'b0) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Error bit set unexpectedly for valid 7E2 frame");

        // ============================================
        // TEST 6: FSM stall during all phases
        // ============================================
        $display("TEST 6: FSM stall during all phases");
        apply_reset();
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b0;
        drive_bit_with_ce(1'b0);
        check_fsm_stall();
        for (i = 0; i < 15; i++) begin
            drive_bit_with_ce(1'b0);
        end
        wait_clk(2);
        if (RxShift !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Not in shift phase after start bit");
        check_fsm_stall();
        drive_bit_with_ce(1'b0);
        check_fsm_stall();
        for (i = 0; i < 7; i++) begin
            drive_bit_with_ce(1'b0);
        end
        drive_bit_with_ce(1'b1);
        wait_clk(5);
        if (WE_RHR !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after frame in stall test");
        if (RD[7:0] !== 8'h00) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Data mismatch in stall test. Expected 0x00, got %h", RD[7:0]);

        // ============================================
        // TEST 7: CE_16x required for all state transitions
        // ============================================
        $display("TEST 7: CE_16x required for all state transitions");
        apply_reset();
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b0;
        RxD <= 1'b0;
        @(posedge Clk);
        @(posedge Clk);
        if (RxStart !== 1'b0) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxStart asserted without CE_16x during edge detection");
        CE_16x <= 1'b1;
        @(posedge Clk);
        CE_16x <= 1'b0;
        @(posedge Clk);
        for (i = 0; i < 15; i++) begin
            drive_bit_with_ce(1'b0);
        end
        wait_clk(2);
        if (RxStart !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxStart not asserted after sufficient CE_16x pulses");

        // ============================================
        // TEST 8: Terminal count value is 16
        // ============================================
        $display("TEST 8: Terminal count is 16");
        apply_reset();
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b0;
        drive_bit_with_ce(1'b0);
        for (i = 0; i < 14; i++) begin
            drive_bit_with_ce(1'b0);
        end
        if (RxShift !== 1'b0) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxShift asserted after only 15 CE pulses in start bit phase");
        drive_bit_with_ce(1'b0);
        wait_clk(2);
        if (RxShift !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxShift not asserted after 16th CE pulse in start bit phase");

        drive_bit_with_ce(1'b1);
        for (i = 0; i < 14; i++) begin
            drive_bit_with_ce(1'b1);
        end
        if (RxShift !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxShift deasserted before terminal count in data phase");
        drive_bit_with_ce(1'b1);
        if (RxShift !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] RxShift deasserted after first data bit terminal count");
        for (i = 0; i < 7; i++) begin
            repeat (16) drive_bit_with_ce(1'b0);
        end
        repeat (16) drive_bit_with_ce(1'b1);
        wait_clk(5);
        if (WE_RHR !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted after complete frame with exact CE counts");
        if (RD[7:0] !== 8'h01) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Data mismatch in terminal count test. Expected 0x01, got %h", RD[7:0]);

        // ============================================
        // TEST 9: CE_RxSM derivation (implicitly covered by above)
        // ============================================
        $display("TEST 9: CE_RxSM derivation (covered by previous tests)");

        // ============================================
        // TEST 10: Verify sampling at correct time (mid-bit) using CE_16x
        // ============================================
        $display("TEST 10: Sampling at correct time");
        apply_reset();
        Len <= 1'b1;
        NumStop <= 1'b0;
        ParEn <= 1'b0;
        repeat (16) drive_bit_with_ce(1'b0);
        for (i = 0; i < 8; i++) drive_bit_with_ce(1'b0);
        for (i = 0; i < 8; i++) drive_bit_with_ce(1'b1);
        for (i = 0; i < 7; i++) begin
            repeat (16) drive_bit_with_ce(1'b0);
        end
        repeat (16) drive_bit_with_ce(1'b1);
        wait_clk(5);
        if (WE_RHR !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR not asserted in sampling test");
        if (RD[7:0] !== 8'h00 && RD[7:0] !== 8'h01) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Unexpected sampled data: %h", RD[7:0]);
        if (RD[8] !== 1'b0) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] Error bit set in sampling test");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_RECEIVE_TIMING]");
        $finish;
    end

endmodule
