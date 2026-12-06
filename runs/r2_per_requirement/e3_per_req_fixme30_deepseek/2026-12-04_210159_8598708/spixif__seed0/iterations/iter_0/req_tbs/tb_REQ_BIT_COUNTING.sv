module tb_REQ_BIT_COUNTING;
    // DUT interface signals
    logic Rst, Clk, LSB, DAV, MISO;
    logic [1:0] Mode;
    logic [2:0] Rate;
    logic [8:0] TD;
    logic FRE, FWE, SS, SCK, MOSI;
    logic [7:0] RD;
    
    // Testbench control
    integer errors = 0;
    logic [7:0] expected_rd;
    
    // Clock generation
    localparam CLK_PERIOD = 10;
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
    
    // Task to reset DUT
    task reset_dut();
        Rst = 1;
        DAV = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        TD = 9'h000;
        MISO = 0;
        @(negedge Clk);
        Rst = 0;
        @(negedge Clk);
    endtask
    
    // Task to wait for a specific number of clock cycles
    task wait_cycles(input int cycles);
        repeat(cycles) @(negedge Clk);
    endtask
    
    // Task to start a transfer
    task start_transfer(input [8:0] data, input logic lsb, input logic [1:0] mode, input logic [2:0] rate);
        LSB = lsb;
        Mode = mode;
        Rate = rate;
        TD = data;
        @(negedge Clk);
        DAV = 1;
        @(negedge Clk);
        DAV = 0;
    endtask
    
    // Task to check bit counter behavior
    // We verify by observing SCK edges and MOSI data
    task check_bit_counter();
        // After starting transfer, SS should go low
        // We'll count SCK edges to verify 8 bits are transferred
        int sck_edges;
        logic [7:0] received_bits;
        logic [7:0] expected_bits;
        
        // Wait for SS to go low
        wait(SS == 0);
        
        // Count SCK edges and capture MOSI data
        sck_edges = 0;
        received_bits = 0;
        
        // Sample MOSI on each SCK edge (both posedge and negedge depending on mode)
        // For mode 0: data changes on negedge, sampled on posedge
        // We'll count 8 data bits
        for (int i = 0; i < 8; i++) begin
            @(posedge SCK);
            received_bits[i] = MOSI;
            sck_edges++;
        end
        
        // Check that we got 8 SCK edges
        if (sck_edges != 8) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Expected 8 SCK edges, got %0d", sck_edges);
        end
        
        // Check that FRE is asserted after transfer
        wait(FRE == 1);
        
        // Check FWE is asserted
        if (FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] FWE not asserted after transfer");
        end
        
        // Check SS goes high after transfer
        wait(SS == 1);
    endtask
    
    // Test 1: bit_counter_reset - Verify counter resets to 7 on new transfer
    task test_bit_counter_reset();
        $display("Testing bit_counter_reset...");
        reset_dut();
        
        // Start first transfer
        start_transfer(9'h0AA, 0, 2'b00, 3'b000);
        check_bit_counter();
        
        // Start second transfer immediately - counter should reset
        start_transfer(9'h055, 0, 2'b00, 3'b000);
        check_bit_counter();
        
        $display("bit_counter_reset test passed");
    endtask
    
    // Test 2: bit_counter_decrement - Verify counter decrements on each bit
    task test_bit_counter_decrement();
        $display("Testing bit_counter_decrement...");
        reset_dut();
        
        // Start transfer with known data pattern
        // MSB first: 0xAA = 10101010
        start_transfer(9'h0AA, 0, 2'b00, 3'b000);
        
        // Wait for SS low
        wait(SS == 0);
        
        // Check MOSI sequence for MSB-first
        // Expected: 1,0,1,0,1,0,1,0
        logic [7:0] expected_seq = 8'b10101010;
        logic [7:0] actual_seq;
        
        for (int i = 0; i < 8; i++) begin
            @(posedge SCK);
            actual_seq[i] = MOSI;
        end
        
        if (actual_seq !== expected_seq) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] MOSI sequence mismatch. Expected %b, got %b", expected_seq, actual_seq);
        end
        
        // Wait for transfer completion
        wait(FRE == 1);
        wait(SS == 1);
        
        $display("bit_counter_decrement test passed");
    endtask
    
    // Test 3: terminal_count_reached - Verify TC_BitCnt when counter reaches zero
    task test_terminal_count_reached();
        $display("Testing terminal_count_reached...");
        reset_dut();
        
        // Start transfer
        start_transfer(9'h0FF, 0, 2'b00, 3'b000);
        
        // Wait for SS low
        wait(SS == 0);
        
        // Count SCK edges - should be exactly 8
        int edge_count = 0;
        while (SS == 0) begin
            @(posedge SCK);
            edge_count++;
            if (edge_count > 8) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] More than 8 SCK edges before SS goes high");
            end
        end
        
        if (edge_count != 8) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Expected 8 SCK edges, got %0d", edge_count);
        end
        
        // Verify FRE and FWE are asserted
        if (FRE !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] FRE not asserted after terminal count");
        end
        if (FWE !== 1) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] FWE not asserted after terminal count");
        end
        
        $display("terminal_count_reached test passed");
    endtask
    
    // Test LSB-first mode
    task test_lsb_first();
        $display("Testing LSB-first mode...");
        reset_dut();
        
        // Start transfer with LSB first: 0xAA = 10101010, LSB first = 01010101
        start_transfer(9'h0AA, 1, 2'b00, 3'b000);
        
        wait(SS == 0);
        
        logic [7:0] expected_seq = 8'b01010101;
        logic [7:0] actual_seq;
        
        for (int i = 0; i < 8; i++) begin
            @(posedge SCK);
            actual_seq[i] = MOSI;
        end
        
        if (actual_seq !== expected_seq) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first MOSI sequence mismatch. Expected %b, got %b", expected_seq, actual_seq);
        end
        
        wait(FRE == 1);
        wait(SS == 1);
        
        $display("LSB-first test passed");
    endtask
    
    // Test different SPI modes
    task test_spi_modes();
        $display("Testing SPI modes...");
        
        // Test mode 1 (CPOL=0, CPHA=1)
        reset_dut();
        start_transfer(9'h0AA, 0, 2'b01, 3'b000);
        wait(SS == 0);
        // Count edges - should still be 8
        int edge_count = 0;
        while (SS == 0) begin
            @(posedge SCK);
            edge_count++;
            if (edge_count > 8) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 1: More than 8 SCK edges");
            end
        end
        if (edge_count != 8) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 1: Expected 8 SCK edges, got %0d", edge_count);
        end
        
        // Test mode 2 (CPOL=1, CPHA=0)
        reset_dut();
        start_transfer(9'h0AA, 0, 2'b10, 3'b000);
        wait(SS == 0);
        edge_count = 0;
        while (SS == 0) begin
            @(posedge SCK);
            edge_count++;
            if (edge_count > 8) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 2: More than 8 SCK edges");
            end
        end
        if (edge_count != 8) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 2: Expected 8 SCK edges, got %0d", edge_count);
        end
        
        // Test mode 3 (CPOL=1, CPHA=1)
        reset_dut();
        start_transfer(9'h0AA, 0, 2'b11, 3'b000);
        wait(SS == 0);
        edge_count = 0;
        while (SS == 0) begin
            @(posedge SCK);
            edge_count++;
            if (edge_count > 8) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 3: More than 8 SCK edges");
            end
        end
        if (edge_count != 8) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 3: Expected 8 SCK edges, got %0d", edge_count);
        end
        
        $display("SPI modes test passed");
    endtask
    
    // Test different rates
    task test_rates();
        $display("Testing rates...");
        
        // Test rate 1
        reset_dut();
        start_transfer(9'h0AA, 0, 2'b00, 3'b001);
        wait(SS == 0);
        int edge_count = 0;
        while (SS == 0) begin
            @(posedge SCK);
            edge_count++;
            if (edge_count > 8) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] Rate 1: More than 8 SCK edges");
            end
        end
        if (edge_count != 8) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Rate 1: Expected 8 SCK edges, got %0d", edge_count);
        end
        
        // Test rate 7 (max)
        reset_dut();
        start_transfer(9'h0AA, 0, 2'b00, 3'b111);
        wait(SS == 0);
        edge_count = 0;
        while (SS == 0) begin
            @(posedge SCK);
            edge_count++;
            if (edge_count > 8) begin
                $fatal(1, "FAIL: [REQ_BIT_COUNTING] Rate 7: More than 8 SCK edges");
            end
        end
        if (edge_count != 8) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Rate 7: Expected 8 SCK edges, got %0d", edge_count);
        end
        
        $display("Rates test passed");
    endtask
    
    // Test data reception
    task test_data_reception();
        $display("Testing data reception...");
        reset_dut();
        
        // Set MISO data pattern
        MISO = 1;
        
        // Start transfer
        start_transfer(9'h000, 0, 2'b00, 3'b000);
        
        // Wait for completion
        wait(FWE == 1);
        
        // Check RD value - should be 0xFF if MISO was high for all bits
        if (RD !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Received data mismatch. Expected 0xFF, got 0x%02h", RD);
        end
        
        // Test with MISO low
        reset_dut();
        MISO = 0;
        start_transfer(9'h000, 0, 2'b00, 3'b000);
        wait(FWE == 1);
        
        if (RD !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_BIT_COUNTING] Received data mismatch. Expected 0x00, got 0x%02h", RD);
        }
        
        $display("Data reception test passed");
    endtask
    
    // Main test sequence
    initial begin
        Clk = 0;
        Rst = 0;
        DAV = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        TD = 9'h000;
        MISO = 0;
        
        // Run all tests
        test_bit_counter_reset();
        test_bit_counter_decrement();
        test_terminal_count_reached();
        test_lsb_first();
        test_spi_modes();
        test_rates();
        test_data_reception();
        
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
