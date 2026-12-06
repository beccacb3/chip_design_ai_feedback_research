module tb_REQ_CLK_DIV_RESET;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period in ns
    localparam RESET_TIME = 10; // Reset time in ns
    localparam CLK_25_PERIOD = 40; // Expected period for clk_25 in ns

    // DUT signals
    reg reset_n;
    reg clk_50;
    wire clk_25; // Added to observe the divided clock
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;

    // Instantiate the DUT
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(3'b000), // Not used in this test
        .read_data(3'b000), // Not used in this test
        .SW(9'b000000000), // Not used in this test
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );

    // Clock generation
    initial begin
        clk_50 = 0;
        forever #(CLK_PERIOD / 2) clk_50 = ~clk_50; // Toggle clock every half period
    end

    // Reset and check clk_25 behavior
    initial begin
        // Initialize reset
        reset_n = 0;
        #(RESET_TIME); // Hold reset for a short duration
        reset_n = 1; // Release reset

        // Wait for a few clock cycles to observe clk_25 behavior
        wait(clk_50); // Wait for the first rising edge of clk_50
        check_clk_25();
        
        // Continue checking for a few more cycles
        repeat(10) begin
            @(posedge clk_50);
            check_clk_25();
        end

        // End simulation
        $display("PASS: [REQ_CLK_DIV_RESET]");
        $finish;
    end

    // Task to check clk_25 behavior
    task check_clk_25;
        reg clk_25_expected;
        static int clk_25_counter = 0; // Counter for expected clk_25 toggles
        begin
            // Calculate expected clk_25 state based on the counter
            clk_25_expected = (clk_25_counter % 2 == 0) ? 1 : 0; // Expected clk_25 state
            if (dut.clk_25 !== clk_25_expected) begin // Check against DUT's clk_25
                $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] clk_25 did not toggle correctly");
            end
            
            // Increment the counter every time clk_50 rises
            clk_25_counter++;
        end
    endtask

endmodule
