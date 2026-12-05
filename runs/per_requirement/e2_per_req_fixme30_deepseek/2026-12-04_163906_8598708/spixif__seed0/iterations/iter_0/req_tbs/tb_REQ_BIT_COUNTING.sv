module tb_REQ_BIT_COUNTING;
    // DUT signals
    logic Rst, Clk, LSB, DAV, MISO;
    logic [1:0] Mode;
    logic [2:0] Rate;
    logic [8:0] TD;
    logic FRE, FWE, SS, SCK, MOSI;
    logic [7:0] RD;

    // Testbench control
    integer errors = 0;
    integer test_id = 0;

    // Clock generation
    localparam CLK_PERIOD = 10;
    initial Clk = 0;
    always #(CLK_PERIOD/2) Clk = ~Clk;

    // DUT instantiation
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .FRE(FRE),
        .TD(TD),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );

    // Task to apply reset
    task apply_reset();
        Rst = 1;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;
        @(posedge Clk);
        #1;
        Rst = 0;
        @(posedge Clk);
        #1;
    endtask

    // Task to start a transfer with given parameters
    task start_transfer(input logic lsb_val, input logic [1:0] mode_val, input logic [2:0] rate_val, input logic [8:0] td_val);
        LSB = lsb_val;
        Mode = mode_val;
        Rate = rate_val;
        TD = td_val;
        DAV = 1;
        @(posedge Clk);
        #1;
        DAV = 0;
    endtask

    // Task to wait for a specific number of clock cycles
    task wait_cycles(input int cycles);
        repeat(cycles) @(posedge Clk);
        #1;
    endtask

    // Task to check bit counter behavior
    // We indirectly observe BitCnt through SCK and MOSI behavior
    // Since BitCnt is internal, we verify via transfer completion and timing

    // Test 1: bit_counter_reset - Verify counter resets to 7 on new transfer
    task test_bit_counter_reset();
        test_id = 1;
        $display("Test %0d: bit_counter_reset", test_id);
        apply_reset();
        
        // Start a transfer with known data
        start_transfer(0, 2'b00, 3'b000, 9'b10101010_1);
        
        // After transfer starts, verify SS goes low (transfer active)
        #1;
        if (SS !== 0) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] SS not low after transfer start");
        end
        
        // Wait for transfer to complete (8 bits + setup)
        // With Rate=0, each bit takes 2 clock cycles (CE_Cntr divides by 2)
        // Total ~16-20 cycles
        wait_cycles(20);
        
        // Check FWE asserted (transfer complete)
        if (FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] FWE not asserted after transfer");
        end
        
        // Start another transfer immediately - counter should reset
        start_transfer(0, 2'b00, 3'b000, 9'b11001100_0);
        #1;
        if (SS !== 0) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] SS not low for second transfer");
        end
        
        // Verify transfer completes correctly (counter reset worked)
        wait_cycles(20);
        if (FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Second transfer did not complete");
        end
    endtask

    // Test 2: bit_counter_decrement - Verify counter decrements properly
    task test_bit_counter_decrement();
        test_id = 2;
        $display("Test %0d: bit_counter_decrement", test_id);
        apply_reset();
        
        // Start transfer with MSB-first, mode 0
        start_transfer(0, 2'b00, 3'b001, 9'b10000000_0);
        
        // With Rate=1, each bit takes 4 clock cycles
        // Monitor MOSI to verify bits shift out in correct order
        // MSB first: TD[7] should appear first on MOSI
        
        // Wait for first bit to appear
        wait_cycles(4);
        #1;
        // First bit should be TD[7] = 1
        if (MOSI !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] First bit (MSB) not correct");
        end
        
        // Wait for second bit
        wait_cycles(4);
        #1;
        // Second bit should be TD[6] = 0
        if (MOSI !== 0) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Second bit not correct");
        end
        
        // Wait for third bit
        wait_cycles(4);
        #1;
        // Third bit should be TD[5] = 0
        if (MOSI !== 0) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Third bit not correct");
        end
        
        // Complete the transfer
        wait_cycles(20);
        if (FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Transfer did not complete");
        end
    endtask

    // Test 3: terminal_count_reached - Verify TC_BitCnt behavior
    task test_terminal_count_reached();
        test_id = 3;
        $display("Test %0d: terminal_count_reached", test_id);
        apply_reset();
        
        // Start transfer with LSB-first to test different ordering
        start_transfer(1, 2'b00, 3'b000, 9'b00000001_0);
        
        // LSB first: TD[0] should appear first
        wait_cycles(2);
        #1;
        if (MOSI !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB first bit not correct");
        end
        
        // Wait for transfer to complete
        wait_cycles(20);
        
        // After transfer, FWE should be asserted (terminal count reached)
        if (FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] FWE not asserted after terminal count");
        end
        
        // FRE should also be asserted at end of frame
        if (FRE !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] FRE not asserted at frame end");
        end
        
        // Verify RD contains received data (MISO was 0, so RD should be 0)
        if (RD !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] RD not correct after transfer");
        end
    endtask

    // Test 4: Verify counter reset on terminal count (continuous transfers)
    task test_counter_reset_on_terminal();
        test_id = 4;
        $display("Test %0d: counter_reset_on_terminal", test_id);
        apply_reset();
        
        // Start first transfer
        start_transfer(0, 2'b00, 3'b000, 9'b11110000_0);
        wait_cycles(20);
        
        // Check FWE asserted
        if (FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] First transfer FWE not asserted");
        end
        
        // Start second transfer immediately - counter should reset from terminal count
        start_transfer(0, 2'b00, 3'b000, 9'b00001111_0);
        #1;
        
        // Verify transfer starts correctly
        if (SS !== 0) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] SS not low for transfer after terminal");
        end
        
        // Complete second transfer
        wait_cycles(20);
        if (FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Second transfer after terminal failed");
        end
    endtask

    // Test 5: Verify bit counter with different rates
    task test_bit_counter_rates();
        test_id = 5;
        $display("Test %0d: bit_counter_rates", test_id);
        apply_reset();
        
        // Test with Rate=2 (8 clock cycles per bit)
        start_transfer(0, 2'b00, 3'b010, 9'b10101010_0);
        
        // First bit should appear after 8 cycles
        wait_cycles(8);
        #1;
        if (MOSI !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Rate=2 first bit incorrect");
        end
        
        // Complete transfer
        wait_cycles(60);
        if (FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Rate=2 transfer not complete");
        end
        
        // Test with Rate=7 (max rate)
        start_transfer(0, 2'b00, 3'b111, 9'b01010101_0);
        wait_cycles(8);
        #1;
        if (MOSI !== 0) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Rate=7 first bit incorrect");
        end
        
        wait_cycles(60);
        if (FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Rate=7 transfer not complete");
        end
    endtask

    // Test 6: Verify counter with different SPI modes
    task test_bit_counter_modes();
        test_id = 6;
        $display("Test %0d: bit_counter_modes", test_id);
        apply_reset();
        
        // Test Mode=1 (CPHA=1)
        start_transfer(0, 2'b01, 3'b000, 9'b11001100_0);
        wait_cycles(20);
        if (FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode=1 transfer not complete");
        end
        
        // Test Mode=2 (CPOL=1)
        start_transfer(0, 2'b10, 3'b000, 9'b00110011_0);
        wait_cycles(20);
        if (FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode=2 transfer not complete");
        end
        
        // Test Mode=3 (CPOL=1, CPHA=1)
        start_transfer(0, 2'b11, 3'b000, 9'b11100011_0);
        wait_cycles(20);
        if (FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode=3 transfer not complete");
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_BIT_COUNTING tests");
        
        // Run all tests
        test_bit_counter_reset();
        test_bit_counter_decrement();
        test_terminal_count_reached();
        test_counter_reset_on_terminal();
        test_bit_counter_rates();
        test_bit_counter_modes();
        
        // All tests passed
        $display("PASS: [REQ_BIT_COUNTING]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_BIT_COUNTING] Testbench timeout");
    end

endmodule
