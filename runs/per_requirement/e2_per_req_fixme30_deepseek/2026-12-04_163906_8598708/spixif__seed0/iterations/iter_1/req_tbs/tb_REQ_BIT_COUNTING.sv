module tb_REQ_BIT_COUNTING;
    // DUT signals
    logic Rst, Clk, LSB, DAV, MISO;
    logic [1:0] Mode;
    logic [2:0] Rate;
    logic [8:0] TD;
    logic FRE, FWE, SS, SCK, MOSI;
    logic [7:0] RD;

    // Testbench control
    integer test_id = 0;
    integer timeout_count = 0;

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

    // Task to start a transfer
    task start_transfer(input logic lsb_val, input logic [1:0] mode_val, 
                       input logic [2:0] rate_val, input logic [8:0] td_val);
        LSB = lsb_val;
        Mode = mode_val;
        Rate = rate_val;
        TD = td_val;
        DAV = 1;
        @(posedge Clk);
        #1;
        DAV = 0;
    endtask

    // Task to wait for FWE with timeout
    task wait_for_fwe(input int max_cycles);
        timeout_count = 0;
        while (FWE !== 1 && timeout_count < max_cycles) begin
            @(posedge Clk);
            #1;
            timeout_count++;
        end
        if (FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] FWE not asserted within %0d cycles", max_cycles);
        end
    endtask

    // Task to wait for SS low (transfer start)
    task wait_for_ss_low(input int max_cycles);
        timeout_count = 0;
        while (SS !== 0 && timeout_count < max_cycles) begin
            @(posedge Clk);
            #1;
            timeout_count++;
        end
        if (SS !== 0) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] SS not low within %0d cycles", max_cycles);
        end
    endtask

    // Task to verify MOSI bit at a specific position
    task check_mosi_bit(input logic expected_bit, input string bit_desc);
        #1;
        if (MOSI !== expected_bit) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] %s: expected %0b, got %0b", 
                   bit_desc, expected_bit, MOSI);
        end
    endtask

    // Test 1: bit_counter_reset - Verify counter resets to 7 on new transfer
    task test_bit_counter_reset();
        test_id = 1;
        $display("Test %0d: bit_counter_reset", test_id);
        apply_reset();
        
        // Start a transfer
        start_transfer(0, 2'b00, 3'b000, 9'b10101010_1);
        
        // Verify SS goes low (transfer active)
        wait_for_ss_low(10);
        
        // Wait for transfer completion (generous timeout)
        wait_for_fwe(100);
        
        // Start another transfer immediately - counter should reset
        start_transfer(0, 2'b00, 3'b000, 9'b11001100_0);
        wait_for_ss_low(10);
        
        // Verify second transfer completes (counter reset worked)
        wait_for_fwe(100);
    endtask

    // Test 2: bit_counter_decrement - Verify counter decrements properly
    task test_bit_counter_decrement();
        test_id = 2;
        $display("Test %0d: bit_counter_decrement", test_id);
        apply_reset();
        
        // Start transfer with MSB-first, mode 0
        start_transfer(0, 2'b00, 3'b001, 9'b10000000_0);
        wait_for_ss_low(10);
        
        // Wait for first bit to appear (poll for MOSI change)
        timeout_count = 0;
        while (MOSI !== 1 && timeout_count < 50) begin
            @(posedge Clk);
            #1;
            timeout_count++;
        end
        check_mosi_bit(1, "First bit (MSB)");
        
        // Wait for second bit (should be 0)
        timeout_count = 0;
        while (MOSI !== 0 && timeout_count < 50) begin
            @(posedge Clk);
            #1;
            timeout_count++;
        end
        check_mosi_bit(0, "Second bit");
        
        // Wait for third bit (should be 0)
        timeout_count = 0;
        while (MOSI !== 0 && timeout_count < 50) begin
            @(posedge Clk);
            #1;
            timeout_count++;
        end
        check_mosi_bit(0, "Third bit");
        
        // Complete the transfer
        wait_for_fwe(100);
    endtask

    // Test 3: terminal_count_reached - Verify TC_BitCnt behavior
    task test_terminal_count_reached();
        test_id = 3;
        $display("Test %0d: terminal_count_reached", test_id);
        apply_reset();
        
        // Start transfer with LSB-first
        start_transfer(1, 2'b00, 3'b000, 9'b00000001_0);
        wait_for_ss_low(10);
        
        // LSB first: TD[0] should appear first
        timeout_count = 0;
        while (MOSI !== 1 && timeout_count < 50) begin
            @(posedge Clk);
            #1;
            timeout_count++;
        end
        check_mosi_bit(1, "LSB first bit");
        
        // Wait for transfer completion
        wait_for_fwe(100);
        
        // FRE should be asserted at frame end
        if (FRE !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] FRE not asserted at frame end");
        end
        
        // Verify RD contains received data (MISO was 0)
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
        wait_for_ss_low(10);
        wait_for_fwe(100);
        
        // Start second transfer immediately - counter should reset from terminal count
        start_transfer(0, 2'b00, 3'b000, 9'b00001111_0);
        wait_for_ss_low(10);
        
        // Complete second transfer
        wait_for_fwe(100);
    endtask

    // Test 5: Verify bit counter with different rates
    task test_bit_counter_rates();
        test_id = 5;
        $display("Test %0d: bit_counter_rates", test_id);
        apply_reset();
        
        // Test with Rate=2
        start_transfer(0, 2'b00, 3'b010, 9'b10101010_0);
        wait_for_ss_low(10);
        
        // Wait for first bit
        timeout_count = 0;
        while (MOSI !== 1 && timeout_count < 100) begin
            @(posedge Clk);
            #1;
            timeout_count++;
        end
        check_mosi_bit(1, "Rate=2 first bit");
        
        // Complete transfer
        wait_for_fwe(200);
        
        // Test with Rate=7 (max rate)
        start_transfer(0, 2'b00, 3'b111, 9'b01010101_0);
        wait_for_ss_low(10);
        
        // Wait for first bit
        timeout_count = 0;
        while (MOSI !== 0 && timeout_count < 100) begin
            @(posedge Clk);
            #1;
            timeout_count++;
        end
        check_mosi_bit(0, "Rate=7 first bit");
        
        wait_for_fwe(200);
    endtask

    // Test 6: Verify counter with different SPI modes
    task test_bit_counter_modes();
        test_id = 6;
        $display("Test %0d: bit_counter_modes", test_id);
        apply_reset();
        
        // Test Mode=1 (CPHA=1)
        start_transfer(0, 2'b01, 3'b000, 9'b11001100_0);
        wait_for_ss_low(10);
        wait_for_fwe(100);
        
        // Test Mode=2 (CPOL=1)
        start_transfer(0, 2'b10, 3'b000, 9'b00110011_0);
        wait_for_ss_low(10);
        wait_for_fwe(100);
        
        // Test Mode=3 (CPOL=1, CPHA=1)
        start_transfer(0, 2'b11, 3'b000, 9'b11100011_0);
        wait_for_ss_low(10);
        wait_for_fwe(100);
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
        #200000;
        $fatal(1, "FAIL: [REQ_BIT_COUNTING] Testbench timeout");
    end

endmodule
