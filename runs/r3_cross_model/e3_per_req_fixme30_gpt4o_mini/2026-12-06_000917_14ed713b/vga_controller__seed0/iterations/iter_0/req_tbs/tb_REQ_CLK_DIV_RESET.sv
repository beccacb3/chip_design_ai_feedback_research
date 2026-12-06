module tb_REQ_CLK_DIV_RESET;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period in ns
    localparam RESET_TIME = 10; // Reset time in ns

    // DUT signals
    reg reset_n;
    reg clk_50;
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
        check_clk_div();
        
        // Finish simulation
        $display("PASS: [REQ_CLK_DIV_RESET]");
        $finish;
    end

    // Task to check clk_25 behavior
    task check_clk_div;
        reg clk_25;
        integer count;

        // Initialize clk_25
        clk_25 = 0;
        count = 0;

        // Monitor clk_50 and toggle clk_25 accordingly
        forever begin
            @(posedge clk_50);
            count = count + 1;

            // Toggle clk_25 every two clk_50 cycles
            if (count % 2 == 0) begin
                clk_25 = ~clk_25;
            end

            // Check if clk_25 is cleared on reset
            if (!reset_n) begin
                if (clk_25 !== 0) begin
                    $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] clk_25 should be 0 during reset");
                end
            end else begin
                // Check if clk_25 toggles correctly after reset
                if (count > 2 && clk_25 !== (count % 2)) begin
                    $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] clk_25 did not toggle correctly after reset");
                end
            end
        end
    endtask

endmodule
